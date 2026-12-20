import '../core/models/cleanup_item.dart';
import 'scanner.dart';

class SystemScanner extends BaseScanner {
  @override
  CleanupCategory get category => CleanupCategory.system;

  @override
  Future<List<CleanupItem>> scan(ScanContext ctx) async {
    final items = <CleanupItem>[];

    // 1. Time Machine local snapshots (official tmutil)
    final tmOut = await ctx.disk.runTool('tmutil', ['listlocalsnapshots', '/']);
    if (tmOut != null) {
      final dates = RegExp(r'com\.apple\.TimeMachine\.([0-9\-]+)\.local')
          .allMatches(tmOut)
          .map((m) => m.group(1)!)
          .toList();
      if (dates.isNotEmpty) {
        items.add(
          CleanupItem(
            id: 'system_tm_snapshots',
            category: category,
            title: 'Time Machine Local Snapshots (${dates.length})',
            subtitle: 'macOS APFS snapshots counted under System Data',
            paths: const ['/'],
            sizeBytes: 0,
            safety: SafetyLevel.checkFirst,
            privilege: PrivilegeLevel.admin,
            deleteCommand: dates
                .map((d) => 'sudo tmutil deletelocalsnapshots $d')
                .join('\n'),
            dryRunCommand: 'tmutil listlocalsnapshots /',
            reason: 'macOS normally purges snapshots automatically when space runs low. Use Terminal commands to drop manually.',
            tags: const ['Snapshots', 'tmutil'],
          ),
        );
      }
    }

    // 2. Temp clones, logs, MobileSync backups, Trash, Read-only Apple Assets
    final specs = <Future<CleanupItem?>>[
      ctx.pathRule(
        id: 'system_var_chrome_clones',
        category: category,
        title: 'Temporary App Code-Sign Clones',
        subtitle: '/private/var/folders temporary Chrome clones (often clears on reboot)',
        paths: const ['/private/var/folders'],
        safety: SafetyLevel.systemManaged,
        privilege: PrivilegeLevel.readOnly,
        reason: 'Managed by macOS; typically cleared automatically after restarting your Mac.',
        tags: const ['System', 'Reboot'],
      ),
      ctx.pathRule(
        id: 'system_user_logs',
        category: category,
        title: 'User Application Logs',
        subtitle: '~/Library/Logs (Google, CoreSimulator, etc.)',
        paths: const ['~/Library/Logs'],
        safety: SafetyLevel.safe,
        reason: 'Safe to clear old application logs.',
        tags: const ['Logs'],
      ),
      ctx.pathRule(
        id: 'system_mobilesync_backups',
        category: category,
        title: 'Local iPhone / iPad Backups',
        subtitle: '~/Library/Application Support/MobileSync/Backup',
        paths: const ['~/Library/Application Support/MobileSync/Backup'],
        safety: SafetyLevel.checkFirst,
        privilege: PrivilegeLevel.fullDiskAccess,
        reason: 'Requires Full Disk Access. Only delete backups you no longer need.',
        tags: const ['Backups', 'iOS'],
      ),
      ctx.pathRule(
        id: 'system_trash',
        category: category,
        title: 'Trash',
        subtitle: 'Files currently waiting in ~/.Trash',
        paths: const ['~/.Trash'],
        safety: SafetyLevel.checkFirst,
        reason: 'Emptying Trash permanently frees space.',
        deleteCommand: 'rm -rf ~/.Trash/*',
        tags: const ['Trash'],
      ),
      ctx.pathRule(
        id: 'system_apple_ai_assets',
        category: category,
        title: 'Apple Intelligence & Siri Assets (Read-Only)',
        subtitle: 'macOS system-managed models in /System/Library/AssetsV2',
        paths: const [
          '/System/Library/AssetsV2/com_apple_MobileAsset_UAF_Siri_Understanding',
          '/System/Library/AssetsV2/com_apple_MobileAsset_UAF_FOVI',
          '/System/Library/AssetsV2/com_apple_MobileAsset_UAF_Photos_SpatialPhotosRelive',
        ],
        safety: SafetyLevel.systemManaged,
        privilege: PrivilegeLevel.readOnly,
        reason: 'Protected by SIP and managed by macOS. Shown for transparency only.',
        tags: const ['SIP', 'Read-Only'],
      ),
    ];

    for (final item in await Future.wait(specs)) {
      if (item != null) items.add(item);
    }
    return items;
  }
}
