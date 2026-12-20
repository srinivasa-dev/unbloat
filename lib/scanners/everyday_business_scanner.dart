import 'dart:io';

import 'package:path/path.dart' as p;

import '../core/models/cleanup_item.dart';
import 'scanner.dart';

class EverydayBusinessScanner extends BaseScanner {
  @override
  CleanupCategory get category => CleanupCategory.everydayBusiness;

  @override
  Future<List<CleanupItem>> scan(ScanContext ctx) async {
    final items = <CleanupItem>[];
    final specs = <Future<CleanupItem?>>[
      ctx.pathRule(
        id: 'everyday_slack_cache',
        category: category,
        title: 'Slack Cache',
        subtitle: 'App cache, GPU & Service Worker cache (messages untouched)',
        paths: const [
          '~/Library/Application Support/Slack/Cache',
          '~/Library/Application Support/Slack/Code Cache',
          '~/Library/Application Support/Slack/GPUCache',
          '~/Library/Application Support/Slack/Service Worker/CacheStorage',
          '~/Library/Caches/com.tinyspeck.slackmacgap',
        ],
        safety: SafetyLevel.safe,
        reason:
            'Workspaces, auth, and messages remain stored on Slack servers.',
        tags: const ['Chat', 'Business'],
      ),
      ctx.pathRule(
        id: 'everyday_teams_cache',
        category: category,
        title: 'Microsoft Teams Cache',
        subtitle: 'Meeting & web cache (keeps sign-in & messages)',
        paths: const [
          '~/Library/Caches/com.microsoft.teams2',
          '~/Library/Caches/com.microsoft.teams',
          '~/Library/Application Support/Microsoft/Teams/Cache',
          '~/Library/Application Support/Microsoft/Teams/Service Worker/CacheStorage',
        ],
        safety: SafetyLevel.safe,
        reason: 'Rebuildable browser cache inside Teams.',
        tags: const ['Business', 'Meetings'],
      ),
      ctx.pathRule(
        id: 'everyday_zoom_cache',
        category: category,
        title: 'Zoom Cache & Logs',
        subtitle: 'App cache and old meeting logs',
        paths: const [
          '~/Library/Caches/us.zoom.xos',
          '~/Library/Application Support/zoom.us/data/Logs',
          '~/Library/Logs/zoom.us',
        ],
        safety: SafetyLevel.safe,
        reason: 'Logs and temp cache rebuild automatically.',
        tags: const ['Business', 'Meetings'],
      ),
      ctx.pathRule(
        id: 'everyday_zoom_recordings',
        category: category,
        title: 'Local Zoom Recordings',
        subtitle: 'Recorded meeting video/audio files in Documents/Zoom',
        paths: const ['~/Documents/Zoom'],
        safety: SafetyLevel.checkFirst,
        reason:
            'May contain important recorded meetings. Check before removing.',
        tags: const ['Business', 'Media'],
      ),
      ctx.pathRule(
        id: 'everyday_discord_cache',
        category: category,
        title: 'Discord Cache',
        subtitle: 'Media & app cache (chats untouched)',
        paths: const [
          '~/Library/Application Support/discord/Cache',
          '~/Library/Application Support/discord/Code Cache',
          '~/Library/Application Support/discord/GPUCache',
        ],
        safety: SafetyLevel.safe,
        reason: 'Re-downloaded on demand from Discord.',
        tags: const ['Chat'],
      ),
      ctx.pathRule(
        id: 'everyday_notion_linear_cache',
        category: category,
        title: 'Notion & Linear Caches',
        subtitle: 'Web caches for productivity apps',
        paths: const [
          '~/Library/Application Support/Notion/Cache',
          '~/Library/Application Support/Notion/Code Cache',
          '~/Library/Application Support/Notion/GPUCache',
          '~/Library/Caches/notion.id',
          '~/Library/Caches/com.linear',
        ],
        safety: SafetyLevel.safe,
        reason: 'Does not remove your Notion or Linear workspaces.',
        tags: const ['Business'],
      ),
      ctx.pathRule(
        id: 'everyday_onedrive_dropbox_cache',
        category: category,
        title: 'OneDrive & Dropbox Caches',
        subtitle: 'Sync caches & logs (synced documents untouched)',
        paths: const [
          '~/Library/Caches/com.microsoft.OneDrive',
          '~/Library/Caches/com.microsoft.OneDriveStandaloneUpdater',
          '~/Library/Logs/OneDrive',
          '~/.dropbox/cache',
        ],
        safety: SafetyLevel.safe,
        reason:
            'Only temporary sync caches and logs; never touches synced files.',
        tags: const ['Business', 'Cloud'],
      ),
      ctx.pathRule(
        id: 'everyday_gdrive_cache',
        category: category,
        title: 'Google DriveFS Cache',
        subtitle: 'Offline streaming cache inside DriveFS',
        paths: const ['~/Library/Application Support/Google/DriveFS'],
        safety: SafetyLevel.checkFirst,
        reason:
            'Verify pending uploads finished before removing DriveFS cache.',
        tags: const ['Business', 'Cloud'],
      ),
      ctx.pathRule(
        id: 'everyday_office_cache',
        category: category,
        title: 'Microsoft Office Caches',
        subtitle: 'Word, Excel, PowerPoint & Outlook caches',
        paths: const [
          '~/Library/Caches/com.microsoft.Word',
          '~/Library/Caches/com.microsoft.Excel',
          '~/Library/Caches/com.microsoft.Powerpoint',
          '~/Library/Caches/com.microsoft.Outlook',
        ],
        safety: SafetyLevel.safe,
        reason: 'Leaves all documents and Outlook mail data intact.',
        tags: const ['Business', 'Office'],
      ),
      ctx.pathRule(
        id: 'everyday_mail_downloads',
        category: category,
        title: 'Apple Mail Attachment Cache',
        subtitle: 'Cached attachments downloaded by Mail.app',
        paths: const [
          '~/Library/Containers/com.apple.mail/Data/Library/Mail Downloads',
        ],
        safety: SafetyLevel.checkFirst,
        privilege: PrivilegeLevel.fullDiskAccess,
        reason:
            'Requires Full Disk Access. Attachments stay on your mail server.',
        tags: const ['Business', 'Mail'],
      ),
      ctx.pathRule(
        id: 'everyday_media_caches',
        category: category,
        title: 'Spotify, Stremio & VLC Caches',
        subtitle: 'Streaming and artwork caches',
        paths: const [
          '~/Library/Caches/com.spotify.client',
          '~/Library/Application Support/Spotify/PersistentCache',
          '~/Library/Application Support/stremio-server/stremio-cache',
          '~/Library/Caches/org.videolan.vlc',
        ],
        safety: SafetyLevel.safe,
        reason: 'Streaming buffers rebuild automatically.',
        tags: const ['Media'],
      ),
      ctx.pathRule(
        id: 'everyday_crash_reports',
        category: category,
        title: 'Diagnostic & Crash Reports',
        subtitle: 'Old app crash logs in ~/Library/Logs',
        paths: const [
          '~/Library/Logs/DiagnosticReports',
          '~/Library/Logs/CrashReporter',
        ],
        safety: SafetyLevel.safe,
        reason: 'Safe to remove unless actively debugging a crash.',
        tags: const ['Logs'],
      ),
    ];

    for (final item in await Future.wait(specs)) {
      if (item != null) items.add(item);
    }

    // Old large installers in ~/Downloads (>100 MB, >threshold days old)
    items.addAll(await _scanOldInstallers(ctx));
    return items;
  }

  Future<List<CleanupItem>> _scanOldInstallers(ScanContext ctx) async {
    final downloads = ctx.expand('~/Downloads');
    final entries = await ctx.disk.safeListDir(downloads);
    final cutoff = DateTime.now().subtract(
      Duration(days: ctx.staleDaysThreshold),
    );
    const exts = {'.dmg', '.pkg', '.iso', '.xip'};
    final oldPaths = <String>[];
    var total = 0;

    for (final entry in entries) {
      if (entry is! File) continue;
      final ext = p.extension(entry.path).toLowerCase();
      if (!exts.contains(ext)) continue;
      try {
        final stat = entry.statSync();
        if (stat.size >= 100 * 1000 * 1000 && stat.modified.isBefore(cutoff)) {
          oldPaths.add(entry.path);
          total += stat.size;
        }
      } catch (_) {}
    }

    if (oldPaths.isEmpty) return const [];
    return [
      CleanupItem(
        id: 'everyday_old_installers',
        category: category,
        title: 'Old Installers in Downloads (${oldPaths.length})',
        subtitle:
            '.dmg / .pkg / .iso / .xip files >100 MB & >${ctx.staleDaysThreshold} days old',
        paths: oldPaths,
        sizeBytes: total,
        safety: SafetyLevel.checkFirst,
        privilege: PrivilegeLevel.user,
        reason: 'Once an app is installed in /Applications, its installer can usually be trashed.',
        deleteCommand: oldPaths
            .map((e) => "rm -f '${e.replaceAll("'", "'\\''")}'")
            .join('\n'),
        tags: const ['Downloads'],
      ),
    ];
  }
}
