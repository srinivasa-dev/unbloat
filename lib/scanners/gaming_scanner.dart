import 'dart:io';

import 'package:path/path.dart' as p;

import '../core/models/cleanup_item.dart';
import 'scanner.dart';

class GamingScanner extends BaseScanner {
  @override
  CleanupCategory get category => CleanupCategory.gaming;

  @override
  Future<List<CleanupItem>> scan(ScanContext ctx) async {
    final items = <CleanupItem>[];
    final specs = <Future<CleanupItem?>>[
      ctx.pathRule(
        id: 'gaming_steam_caches',
        category: category,
        title: 'Steam Caches & Shader Cache',
        subtitle: 'appcache, depotcache, logs, downloading & shadercache (saves untouched)',
        paths: const [
          '~/Library/Application Support/Steam/appcache',
          '~/Library/Application Support/Steam/depotcache',
          '~/Library/Application Support/Steam/logs',
          '~/Library/Application Support/Steam/htmlcache',
          '~/Library/Application Support/Steam/steamapps/downloading',
          '~/Library/Application Support/Steam/steamapps/shadercache',
        ],
        safety: SafetyLevel.safe,
        reason: 'Never touches userdata/ or game saves; Steam rebuilds caches when needed.',
        tags: const ['Steam'],
      ),
      ctx.pathRule(
        id: 'gaming_epic_cache',
        category: category,
        title: 'Epic Games Launcher Cache',
        subtitle: 'Launcher webcache and logs (games untouched)',
        paths: const [
          '~/Library/Caches/com.epicgames.EpicGamesLauncher',
          '~/Library/Application Support/Epic/EpicGamesLauncher/Saved/webcache',
          '~/Library/Application Support/Epic/EpicGamesLauncher/Saved/webcache_4430',
          '~/Library/Application Support/Epic/EpicGamesLauncher/Saved/Logs',
        ],
        safety: SafetyLevel.safe,
        reason: 'Keeps installed games and account logins intact.',
        tags: const ['Epic'],
      ),
      ctx.pathRule(
        id: 'gaming_battlenet_riot_cache',
        category: category,
        title: 'Battle.net & Riot Caches',
        subtitle: 'Launcher caches and logs',
        paths: const [
          '~/Library/Application Support/Battle.net/Cache',
          '~/Library/Caches/net.battle.bootstrapper',
          '~/Library/Application Support/Riot Games/Riot Client/Logs',
          '~/Library/Caches/com.riotgames.RiotGames.RiotClient',
        ],
        safety: SafetyLevel.safe,
        reason:
            'Pure cache/log data. Game installs and configs stay untouched.',
        tags: const ['Launchers'],
      ),
      ctx.pathRule(
        id: 'gaming_minecraft_logs',
        category: category,
        title: 'Minecraft Logs & Crash Reports',
        subtitle: 'Old logs (worlds & saves/ untouched)',
        paths: const [
          '~/Library/Application Support/minecraft/logs',
          '~/Library/Application Support/minecraft/crash-reports',
        ],
        safety: SafetyLevel.safe,
        reason: 'Never touches saves/, worlds/, or resourcepacks/.',
        tags: const ['Minecraft'],
      ),
      ctx.pathRule(
        id: 'gaming_minecraft_assets',
        category: category,
        title: 'Minecraft Assets & Old Versions',
        subtitle: 'Cached game assets and downloaded version jars',
        paths: const [
          '~/Library/Application Support/minecraft/assets',
          '~/Library/Application Support/minecraft/versions',
        ],
        safety: SafetyLevel.checkFirst,
        reason: 'Re-downloaded on launch; keep if you play offline or use modded versions.',
        tags: const ['Minecraft'],
      ),
      ctx.pathRule(
        id: 'gaming_crossover_whisky',
        category: category,
        title: 'CrossOver & Whisky Bottles',
        subtitle: 'Windows compatibility bottles (review before removing)',
        paths: const [
          '~/Library/Application Support/CrossOver/Bottles',
          '~/Library/Containers/com.isaacmarovitz.Whisky/Bottles',
        ],
        safety: SafetyLevel.checkFirst,
        reason: 'May contain installed Windows games and local saves.',
        tags: const ['Wine', 'Windows'],
      ),
      ctx.pathRule(
        id: 'gaming_emulator_caches',
        category: category,
        title: 'Game Emulator Shader Caches',
        subtitle:
            'Dolphin, PCSX2, RPCS3 & RetroArch caches (ROMs & saves untouched)',
        paths: const [
          '~/Library/Caches/org.dolphin-emu.dolphin',
          '~/Library/Caches/net.pcsx2.pcsx2',
          '~/Library/Caches/net.rpcs3.rpcs3',
          '~/Library/Caches/com.libretro.RetroArch',
          '~/Library/Caches/org.openemu.OpenEmu',
        ],
        safety: SafetyLevel.safe,
        reason: 'Only clears shader/temp caches. ROMs, BIOS, and save states are excluded.',
        tags: const ['Emulators'],
      ),
      ctx.pathRule(
        id: 'gaming_engines_cache',
        category: category,
        title: 'Unity, Unreal & Godot Caches',
        subtitle: 'Editor caches and DerivedDataCache',
        paths: const [
          '~/Library/Caches/Unity',
          '~/Library/Caches/com.epicgames.UnrealEngine',
          '~/Library/Application Support/Epic/UnrealEngine/Common/DerivedDataCache',
          '~/Library/Caches/Godot',
        ],
        safety: SafetyLevel.safe,
        reason: 'Editor caches rebuild when projects reopen.',
        tags: const ['Game Dev'],
      ),
      ctx.pathRule(
        id: 'gaming_unity_assets',
        category: category,
        title: 'Unity Asset Store Cache',
        subtitle: 'Downloaded packages in ~/Library/Unity/Asset Store-5.x',
        paths: const ['~/Library/Unity/Asset Store-5.x'],
        safety: SafetyLevel.checkFirst,
        reason:
            'Purchased assets can be re-downloaded, but large packs take time.',
        tags: const ['Game Dev'],
      ),
    ];

    for (final item in await Future.wait(specs)) {
      if (item != null) items.add(item);
    }

    // List large installed Steam games as Check First awareness items
    final steamCommon = ctx.expand(
      '~/Library/Application Support/Steam/steamapps/common',
    );
    for (final entry in await ctx.disk.safeListDir(steamCommon)) {
      if (entry is! Directory) continue;
      final size = await ctx.disk.getSizeBytes(entry.path);
      if (size < 500 * 1000 * 1000) continue; // >500 MB
      final mod = await ctx.disk.getLastModified(entry.path);
      items.add(
        CleanupItem(
          id: 'gaming_steam_game_${p.basename(entry.path)}',
          category: category,
          title: 'Steam Game: ${p.basename(entry.path)}',
          subtitle:
              'Installed game folder (uninstall via Steam when preferred)',
          paths: [entry.path],
          sizeBytes: size,
          safety: SafetyLevel.checkFirst,
          privilege: PrivilegeLevel.user,
          reason:
              'Flagged for awareness so you can spot forgotten large installs.',
          lastUsedAt: mod,
          tags: const ['Steam', 'Installed'],
        ),
      );
    }

    return items;
  }
}
