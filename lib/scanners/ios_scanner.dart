import 'dart:convert';

import 'package:path/path.dart' as p;

import '../core/models/cleanup_item.dart';
import '../core/services/disk_service.dart';
import 'scanner.dart';

class ParsedSimRuntime {
  const ParsedSimRuntime({
    required this.uuid,
    required this.version,
    required this.build,
    required this.platformIdentifier,
    required this.sizeBytes,
    required this.path,
    this.lastUsedAt,
  });

  final String uuid;
  final String version;
  final String build;
  final String platformIdentifier;
  final int sizeBytes;
  final String path;
  final DateTime? lastUsedAt;
}

class IosScanner extends BaseScanner {
  @override
  CleanupCategory get category => CleanupCategory.ios;

  /// Pure JSON parser exposed for unit tests.
  static List<ParsedSimRuntime> parseSimctlRuntimesJson(String jsonText) {
    final decoded = jsonDecode(jsonText);
    if (decoded is! Map<String, dynamic>) return const [];
    final out = <ParsedSimRuntime>[];
    for (final entry in decoded.entries) {
      final v = entry.value;
      if (v is! Map<String, dynamic>) continue;
      out.add(
        ParsedSimRuntime(
          uuid: entry.key,
          version: v['version'] as String? ?? '?',
          build: v['build'] as String? ?? '?',
          platformIdentifier: v['platformIdentifier'] as String? ?? '',
          sizeBytes: (v['sizeBytes'] as num?)?.toInt() ?? 0,
          path: v['path'] as String? ?? '',
          lastUsedAt: DateTime.tryParse(v['lastUsedAt'] as String? ?? ''),
        ),
      );
    }
    return out;
  }

  /// Cross-checks active simctl runtimes against AssetsV2 `.asset` folders
  /// to detect duplicate unmounted DMG copies (e.g., Cryptex + AssetsV2).
  static Future<Map<String, int>> detectAssetsV2Duplicates({
    required DiskService disk,
    required List<ParsedSimRuntime> runtimes,
    String assetsRoot =
        '/System/Library/AssetsV2/com_apple_MobileAsset_iOSSimulatorRuntime',
  }) async {
    final extraByBuild = <String, int>{};
    final entries = await disk.safeListDir(assetsRoot);
    final activePaths = runtimes.map((r) => p.normalize(r.path)).toSet();

    for (final entry in entries) {
      if (!entry.path.endsWith('.asset')) continue;
      final build =
          await disk.readPlistKey(
            p.join(entry.path, 'Info.plist'),
            'MobileAssetProperties:Build',
          ) ??
          await disk.readPlistKey(p.join(entry.path, 'Info.plist'), 'Build');
      if (build == null || build.isEmpty) continue;
      final isMountedCopy = activePaths.any((ap) => p.isWithin(entry.path, ap));
      if (!isMountedCopy) {
        final sz = await disk.getSizeBytes(entry.path);
        if (sz > 0) {
          extraByBuild[build] = (extraByBuild[build] ?? 0) + sz;
        }
      }
    }
    return extraByBuild;
  }

  @override
  Future<List<CleanupItem>> scan(ScanContext ctx) async {
    final items = <CleanupItem>[];

    // 1. iOS Simulator runtimes (official simctl + duplicate AssetsV2 detector)
    final simJson = await ctx.disk.runTool('xcrun', [
      'simctl',
      'runtime',
      'list',
      '-j',
    ]);
    if (simJson != null && simJson.trim().startsWith('{')) {
      final runtimes = parseSimctlRuntimesJson(simJson);
      final duplicates = await detectAssetsV2Duplicates(
        disk: ctx.disk,
        runtimes: runtimes,
      );
      runtimes.sort((a, b) => b.version.compareTo(a.version));
      final latestVersion = runtimes.isNotEmpty ? runtimes.first.version : null;

      for (final rt in runtimes) {
        final extraBytes = duplicates[rt.build] ?? 0;
        final isDuplicate = extraBytes > 0;
        final isLatest = rt.version == latestVersion;
        final platformLabel = rt.platformIdentifier.contains('watch')
            ? 'watchOS'
            : rt.platformIdentifier.contains('tv')
            ? 'tvOS'
            : rt.platformIdentifier.contains('vision')
            ? 'visionOS'
            : 'iOS';

        items.add(
          CleanupItem(
            id: 'ios_runtime_${rt.uuid}',
            category: category,
            title:
                '$platformLabel ${rt.version} (${rt.build}) Simulator Runtime',
            subtitle: isDuplicate
                ? 'Duplicate copy found (+${formatBytes(extraBytes)} in AssetsV2)'
                : (rt.lastUsedAt == null ? 'Never recorded as used' : rt.path),
            paths: [
              if (rt.path.isNotEmpty) rt.path,
              if (isDuplicate) '/System/Library/AssetsV2/com_apple_MobileAsset_iOSSimulatorRuntime',
            ],
            sizeBytes: rt.sizeBytes + extraBytes,
            safety: isLatest && !isDuplicate
                ? SafetyLevel.protectedKeep
                : SafetyLevel.checkFirst,
            privilege: PrivilegeLevel.officialCli,
            cliExecutable: 'xcrun',
            cliArgs: ['simctl', 'runtime', 'delete', rt.uuid],
            deleteCommand: 'xcrun simctl runtime delete ${rt.uuid}',
            dryRunCommand: 'xcrun simctl runtime list -v',
            isDuplicate: isDuplicate,
            duplicateGroup: isDuplicate ? 'ios_sim_${rt.build}' : null,
            lastUsedAt: rt.lastUsedAt,
            reason: isDuplicate
                ? 'Deleting via Apple simctl removes both the active Cryptex bundle and the duplicate AssetsV2 copy safely.'
                : (isLatest
                      ? 'Latest installed simulator runtime.'
                      : 'Older runtime. Can be re-downloaded from Xcode Settings -> Components anytime.'),
            tags: [
              if (isDuplicate) 'Duplicate',
              if (isLatest) 'Latest',
              'simctl',
            ],
          ),
        );
      }
    }

    // 2. Simulator devices data, Xcode caches, dyld cache, CocoaPods
    final specs = <Future<CleanupItem?>>[
      ctx.pathRule(
        id: 'ios_sim_devices',
        category: category,
        title: 'iOS Simulator Device Data',
        subtitle:
            'App containers inside ~/Library/Developer/CoreSimulator/Devices',
        paths: const ['~/Library/Developer/CoreSimulator/Devices'],
        safety: SafetyLevel.checkFirst,
        privilege: PrivilegeLevel.officialCli,
        cliExecutable: 'xcrun',
        cliArgs: const ['simctl', 'delete', 'unavailable'],
        deleteCommand: 'xcrun simctl delete unavailable',
        reason: 'Prunes unavailable simulator devices safely via simctl.',
        tags: const ['Simulator'],
      ),
      ctx.pathRule(
        id: 'ios_dyld_cache',
        category: category,
        title: 'CoreSimulator dyld Cache',
        subtitle:
            'Root-owned cache in /Library/Developer/CoreSimulator/Caches/dyld',
        paths: const ['/Library/Developer/CoreSimulator/Caches/dyld'],
        safety: SafetyLevel.safe,
        privilege: PrivilegeLevel.admin,
        adminCommandId: 'clear_dir_contents',
        deleteCommand:
            'sudo rm -rf /Library/Developer/CoreSimulator/Caches/dyld/*',
        reason:
            'Xcode rebuilds dyld cache only for runtimes you actually launch.',
        tags: const ['Admin', 'Xcode'],
      ),
      ctx.pathRule(
        id: 'ios_device_support',
        category: category,
        title: 'Xcode iOS DeviceSupport Symbols',
        subtitle: 'Debug symbols downloaded for connected physical devices',
        paths: const [
          '~/Library/Developer/Xcode/iOS DeviceSupport',
          '~/Library/Developer/Xcode/watchOS DeviceSupport',
          '~/Library/Developer/Xcode/tvOS DeviceSupport',
        ],
        safety: SafetyLevel.safe,
        reason: 'Re-downloaded automatically if you reconnect that physical device.',
        tags: const ['Xcode'],
      ),
      ctx.pathRule(
        id: 'ios_derived_data',
        category: category,
        title: 'Xcode DerivedData',
        subtitle: 'Intermediate build artifacts and indexes',
        paths: const ['~/Library/Developer/Xcode/DerivedData'],
        safety: SafetyLevel.safe,
        reason: 'Rebuilt on your next Xcode build.',
        tags: const ['Xcode'],
      ),
      ctx.pathRule(
        id: 'ios_archives',
        category: category,
        title: 'Xcode Archives',
        subtitle: 'Stored .xcarchive release builds',
        paths: const ['~/Library/Developer/Xcode/Archives'],
        safety: SafetyLevel.checkFirst,
        reason: 'May hold release dSYMs needed for crash symbolication.',
        tags: const ['Xcode'],
      ),
      ctx.pathRule(
        id: 'ios_cocoapods',
        category: category,
        title: 'CocoaPods Cache',
        subtitle: 'Downloaded podspecs and tarballs',
        paths: const ['~/Library/Caches/CocoaPods'],
        safety: SafetyLevel.safe,
        reason: 'Re-downloaded on pod install.',
        tags: const ['CocoaPods'],
      ),
    ];

    for (final item in await Future.wait(specs)) {
      if (item != null) items.add(item);
    }
    return items;
  }
}
