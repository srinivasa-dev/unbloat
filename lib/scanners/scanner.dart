import '../core/models/cleanup_item.dart';
import '../core/services/command_builder.dart';
import '../core/services/disk_service.dart';
import '../core/services/project_guard.dart';

class ScanContext {
  const ScanContext({
    required this.disk,
    required this.activeVersions,
    required this.projectRoots,
    required this.staleDaysThreshold,
    this.homeOverride,
  });

  final DiskService disk;
  final ActiveVersionSnapshot activeVersions;
  final List<String> projectRoots;
  final int staleDaysThreshold;
  final String? homeOverride;

  String get home => homeOverride ?? DiskService.homeDir;

  String expand(String path) {
    if (path == '~') return home;
    if (path.startsWith('~/')) return '$home/${path.substring(2)}';
    return path;
  }

  Future<CleanupItem?> pathRule({
    required String id,
    required CleanupCategory category,
    required String title,
    required String subtitle,
    required List<String> paths,
    required SafetyLevel safety,
    PrivilegeLevel privilege = PrivilegeLevel.user,
    required String reason,
    String? adminCommandId,
    String? deleteCommand,
    String? dryRunCommand,
    String? cliExecutable,
    List<String>? cliArgs,
    int minBytes = 1024 * 1024, // 1 MB threshold keeps noise out
    List<String> tags = const [],
  }) async {
    final existing = <String>[];
    var total = 0;
    DateTime? latest;

    for (final raw in paths) {
      final expanded = expand(raw);
      if (!await disk.exists(expanded)) continue;
      final size = await disk.getSizeBytes(expanded);
      if (size <= 0 && privilege != PrivilegeLevel.fullDiskAccess) continue;
      existing.add(expanded);
      total += size;
      final mod = await disk.getLastModified(expanded);
      if (mod != null && (latest == null || mod.isAfter(latest))) {
        latest = mod;
      }
    }

    if (existing.isEmpty) return null;
    if (total < minBytes && privilege != PrivilegeLevel.fullDiskAccess) {
      return null;
    }

    final resolvedCmd =
        deleteCommand ??
        (privilege == PrivilegeLevel.admin
            ? CommandBuilder.safeSudoRemoveCommand(existing, contentsOnly: true)
            : (privilege == PrivilegeLevel.readOnly
                  ? '# Read-only system-managed path'
                  : CommandBuilder.safeRemoveCommand(existing)));

    return CleanupItem(
      id: id,
      category: category,
      title: title,
      subtitle: subtitle,
      paths: existing,
      sizeBytes: total,
      safety: safety,
      privilege: privilege,
      reason: reason,
      adminCommandId: adminCommandId,
      deleteCommand: resolvedCmd,
      dryRunCommand: dryRunCommand ?? CommandBuilder.dryRunCommand(existing),
      cliExecutable: cliExecutable,
      cliArgs: cliArgs,
      lastUsedAt: latest,
      tags: tags,
    );
  }
}

abstract class BaseScanner {
  CleanupCategory get category;
  Future<List<CleanupItem>> scan(ScanContext ctx);
}

class ScannerRunner {
  ScannerRunner({required this.scanners});

  final List<BaseScanner> scanners;

  Future<List<CleanupItem>> runAll(
    ScanContext ctx, {
    void Function(CleanupCategory category, int completed, int total)?
    onProgress,
  }) async {
    final all = <CleanupItem>[];
    var completed = 0;
    for (final scanner in scanners) {
      try {
        final items = await scanner.scan(ctx);
        all.addAll(items);
      } catch (_) {
        // Individual scanner errors never abort the full scan.
      }
      completed++;
      onProgress?.call(scanner.category, completed, scanners.length);
    }
    all.sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes));
    return all;
  }
}
