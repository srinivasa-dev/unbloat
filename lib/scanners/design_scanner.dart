import '../core/models/cleanup_item.dart';
import 'scanner.dart';

class DesignScanner extends BaseScanner {
  @override
  CleanupCategory get category => CleanupCategory.design;

  @override
  Future<List<CleanupItem>> scan(ScanContext ctx) async {
    final items = <CleanupItem>[];
    final specs = <Future<CleanupItem?>>[
      ctx.pathRule(
        id: 'design_figma_cache',
        category: category,
        title: 'Figma Desktop & Font Cache',
        subtitle: 'Desktop cache & FontCache (keeps login & plugin config)',
        paths: const [
          '~/Library/Caches/com.figma.Desktop',
          '~/Library/Application Support/Figma/FontCache',
        ],
        safety: SafetyLevel.safe,
        reason: 'Figma stores your files in the cloud and rebuilds local cache automatically.',
        tags: const ['Figma'],
      ),
      ctx.pathRule(
        id: 'design_sketch_cache',
        category: category,
        title: 'Sketch Cache',
        subtitle: 'Render and preview cache',
        paths: const [
          '~/Library/Caches/com.bohemiancoding.sketch3',
          '~/Library/Application Support/com.bohemiancoding.sketch3/Cache',
        ],
        safety: SafetyLevel.safe,
        reason: 'Never touches your saved .sketch documents.',
        tags: const ['Sketch'],
      ),
      ctx.pathRule(
        id: 'design_sketch_autosave',
        category: category,
        title: 'Sketch & Design Autosaves',
        subtitle: 'Unsaved recovery files in Autosave Information',
        paths: const ['~/Library/Autosave Information'],
        safety: SafetyLevel.checkFirst,
        reason: 'Review carefully so you do not discard unsaved work.',
        tags: const ['Recovery'],
      ),
      ctx.pathRule(
        id: 'design_adobe_cache',
        category: category,
        title: 'Adobe Creative Cloud Media & Disk Cache',
        subtitle: 'Media Cache, Peak Files, PTX, CameraRaw & AE Disk Cache',
        paths: const [
          '~/Library/Caches/Adobe',
          '~/Library/Application Support/Adobe/Common/Media Cache Files',
          '~/Library/Application Support/Adobe/Common/Media Cache',
          '~/Library/Application Support/Adobe/Common/Peak Files',
          '~/Library/Application Support/Adobe/Common/PTX',
          '~/Library/Application Support/Adobe/CameraRaw/Cache',
        ],
        safety: SafetyLevel.safe,
        reason: 'Adobe regenerates media/disk caches as needed. Source .psd/.ai/.xd files are untouched.',
        tags: const ['Adobe'],
      ),
      ctx.pathRule(
        id: 'design_adobe_autosave',
        category: category,
        title: 'Adobe Auto-Save Folders',
        subtitle: 'Premiere / Adobe automatic recovery files',
        paths: const ['~/Documents/Adobe'],
        safety: SafetyLevel.checkFirst,
        reason:
            'May hold project recovery files or presets. Check manually first.',
        tags: const ['Adobe'],
      ),
      ctx.pathRule(
        id: 'design_affinity_blender',
        category: category,
        title: 'Affinity, Blender & Motion Caches',
        subtitle: 'Affinity, Blender, Rive, Framer, Zeplin & Principle caches',
        paths: const [
          '~/Library/Caches/Blender',
          '~/Library/Caches/com.seriflabs.affinitydesigner2',
          '~/Library/Caches/com.seriflabs.affinityphoto2',
          '~/Library/Caches/com.seriflabs.affinitypublisher2',
          '~/Library/Caches/com.framer.electron',
          '~/Library/Caches/io.zeplin.osx',
          '~/Library/Caches/com.twopixels.principle',
        ],
        safety: SafetyLevel.safe,
        reason: 'Rebuildable caches only; project files are never touched.',
        tags: const ['3D', 'Prototyping'],
      ),
      ctx.pathRule(
        id: 'design_font_cache_user',
        category: category,
        title: 'User Font Cache (ATS)',
        subtitle:
            'macOS font database cache (user fonts in ~/Library/Fonts kept)',
        paths: const ['~/Library/Caches/com.apple.ATS'],
        safety: SafetyLevel.safe,
        deleteCommand: 'atsutil databases -removeUser',
        reason: 'Safe cache rebuild; never removes installed font files.',
        tags: const ['Fonts'],
      ),
      ctx.pathRule(
        id: 'design_font_cache_system',
        category: category,
        title: 'System Font Cache (ATS)',
        subtitle: 'Root-owned font cache in /Library/Caches/com.apple.ATS',
        paths: const ['/Library/Caches/com.apple.ATS'],
        safety: SafetyLevel.safe,
        privilege: PrivilegeLevel.admin,
        adminCommandId: 'clear_dir_contents',
        deleteCommand: 'sudo rm -rf /Library/Caches/com.apple.ATS/*',
        reason: 'Rebuilds cleanly on reboot.',
        tags: const ['Fonts', 'Admin'],
      ),
      ctx.pathRule(
        id: 'design_capture_tools',
        category: category,
        title: 'Screenshot, Video & Image Tool Caches',
        subtitle:
            'CleanShot X, Shottr, ImageOptim, ScreenFlow, Loom & OBS caches',
        paths: const [
          '~/Library/Caches/pl.maketheweb.cleanshotx',
          '~/Library/Caches/cc.ffitch.shottr',
          '~/Library/Caches/net.pornel.ImageOptim',
          '~/Library/Caches/com.loom.desktop',
          '~/Library/Caches/com.obsproject.obs-studio',
        ],
        safety: SafetyLevel.safe,
        reason:
            'Caches only; exported screenshots and recordings are untouched.',
        tags: const ['Media', 'Tools'],
      ),
    ];

    for (final item in await Future.wait(specs)) {
      if (item != null) items.add(item);
    }
    return items;
  }
}
