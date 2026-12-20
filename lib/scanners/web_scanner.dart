import 'dart:io';

import 'package:path/path.dart' as p;

import '../core/models/cleanup_item.dart';
import 'scanner.dart';

class WebScanner extends BaseScanner {
  @override
  CleanupCategory get category => CleanupCategory.web;

  @override
  Future<List<CleanupItem>> scan(ScanContext ctx) async {
    final items = <CleanupItem>[];
    final specs = <Future<CleanupItem?>>[
      ctx.pathRule(
        id: 'web_npm_cache',
        category: category,
        title: 'npm Cache',
        subtitle: '~/.npm/_cacache, _npx & _logs (keeps ~/.npmrc & tokens)',
        paths: const ['~/.npm/_cacache', '~/.npm/_npx', '~/.npm/_logs'],
        safety: SafetyLevel.safe,
        reason: 'Never deletes ~/.npmrc or auth credentials.',
        tags: const ['Node', 'npm'],
      ),
      ctx.pathRule(
        id: 'web_yarn_cache',
        category: category,
        title: 'Yarn Cache',
        subtitle: 'Downloaded Yarn tarballs (keeps .yarnrc*)',
        paths: const [
          '~/Library/Caches/Yarn',
          '~/.yarn/cache',
          '~/.yarn/berry/cache',
        ],
        safety: SafetyLevel.safe,
        reason: 'Rebuildable on next yarn install.',
        tags: const ['Node', 'Yarn'],
      ),
      ctx.pathRule(
        id: 'web_pnpm_store',
        category: category,
        title: 'pnpm Content-Addressable Store',
        subtitle: 'Use pnpm store prune to keep linked projects safe',
        paths: const ['~/Library/pnpm/store', '~/.pnpm-store'],
        safety: SafetyLevel.safe,
        privilege: PrivilegeLevel.officialCli,
        cliExecutable: 'pnpm',
        cliArgs: const ['store', 'prune'],
        deleteCommand: 'pnpm store prune',
        reason:
            'Removes unreferenced packages while keeping active links intact.',
        tags: const ['Node', 'pnpm'],
      ),
      ctx.pathRule(
        id: 'web_bun_corepack_build',
        category: category,
        title: 'Bun, Corepack, node-gyp & TypeScript Caches',
        subtitle: 'Build and package caches (keeps binaries)',
        paths: const [
          '~/.bun/install/cache',
          '~/.cache/node/corepack',
          '~/Library/Caches/node-gyp',
          '~/Library/Caches/typescript',
          '~/.cache/deno',
          '~/.cache/esbuild',
        ],
        safety: SafetyLevel.safe,
        reason: 'Pure cache data rebuilt automatically.',
        tags: const ['Web', 'Build'],
      ),
      ctx.pathRule(
        id: 'web_headless_browsers',
        category: category,
        title: 'Headless Browsers & E2E Caches',
        subtitle: 'Chrome-headless, Playwright, Puppeteer & Cypress downloads',
        paths: const [
          '~/Library/Application Support/Google/Chrome-headless',
          '~/Library/Caches/Google/Chrome-headless',
          '~/Library/Caches/ms-playwright',
          '~/Library/Caches/ms-playwright-go',
          '~/.cache/puppeteer',
          '~/Library/Caches/Cypress',
        ],
        safety: SafetyLevel.safe,
        reason: 'Automated test browsers re-download cleanly when tests run.',
        tags: const ['Testing', 'Browser'],
      ),
      ctx.pathRule(
        id: 'web_browser_caches',
        category: category,
        title: 'Desktop Browser Caches',
        subtitle:
            'Chrome, Arc, Firefox, Brave & Edge (profiles/bookmarks untouched)',
        paths: const [
          '~/Library/Caches/Google/Chrome',
          '~/Library/Caches/company.thebrowser.Browser',
          '~/Library/Caches/Firefox',
          '~/Library/Caches/BraveSoftware',
          '~/Library/Caches/Microsoft Edge',
        ],
        safety: SafetyLevel.safe,
        reason: 'Never deletes history, bookmarks, cookies, extensions, or passwords.',
        tags: const ['Browser'],
      ),
      ctx.pathRule(
        id: 'web_safari_cache',
        category: category,
        title: 'Safari Cache',
        subtitle: 'Protected by macOS TCC (requires Full Disk Access)',
        paths: const ['~/Library/Caches/com.apple.Safari'],
        safety: SafetyLevel.safe,
        privilege: PrivilegeLevel.fullDiskAccess,
        reason:
            'Requires Full Disk Access. Leaves bookmarks and passwords intact.',
        tags: const ['Browser', 'Safari'],
      ),
    ];

    for (final item in await Future.wait(specs)) {
      if (item != null) items.add(item);
    }

    // Old nvm Node versions (protect active .nvmrc / .node-version)
    final nvmRoot = ctx.expand('~/.nvm/versions/node');
    for (final entry in await ctx.disk.safeListDir(nvmRoot)) {
      if (entry is! Directory) continue;
      final ver = p.basename(entry.path).replaceFirst(RegExp(r'^v'), '');
      final size = await ctx.disk.getSizeBytes(entry.path);
      if (size < 10 * 1024 * 1024) continue;
      final isProtected = ctx.activeVersions.nodeVersions.any(
        (v) => ver.startsWith(v),
      );
      items.add(
        CleanupItem(
          id: 'web_nvm_$ver',
          category: category,
          title: 'Node.js v$ver (nvm)',
          subtitle: isProtected
              ? 'Referenced by .nvmrc/.node-version'
              : 'Inactive nvm version',
          paths: [entry.path],
          sizeBytes: size,
          safety: isProtected
              ? SafetyLevel.protectedKeep
              : SafetyLevel.checkFirst,
          privilege: PrivilegeLevel.user,
          reason: isProtected
              ? 'Locked because an opted-in project specifies this Node version.'
              : 'Remove if no project depends on this Node version.',
          tags: [if (isProtected) 'Active', 'nvm'],
        ),
      );
    }

    // Stale project artifacts inside opted-in project roots
    final cutoff = DateTime.now().subtract(
      Duration(days: ctx.staleDaysThreshold),
    );
    for (final root in ctx.projectRoots) {
      for (final project in await ctx.disk.safeListDir(root)) {
        if (project is! Directory) continue;
        final projName = p.basename(project.path);
        for (final entry in const [
          (
            'node_modules',
            SafetyLevel.checkFirst,
            'Re-install with npm/pnpm/yarn install.',
          ),
          (
            '.next/cache',
            SafetyLevel.safe,
            'Next.js rebuilds this cache on next build.',
          ),
          ('.turbo', SafetyLevel.safe, 'Turborepo cache.'),
          ('.vite', SafetyLevel.safe, 'Vite pre-bundle cache.'),
          ('.parcel-cache', SafetyLevel.safe, 'Parcel cache.'),
        ]) {
          final target = p.join(project.path, entry.$1);
          if (!await ctx.disk.exists(target)) continue;
          final mod = await ctx.disk.getLastModified(target);
          if (mod != null && mod.isAfter(cutoff)) continue;
          final size = await ctx.disk.getSizeBytes(target);
          if (size < 10 * 1024 * 1024) continue;
          items.add(
            CleanupItem(
              id: 'web_proj_${projName}_${entry.$1}',
              category: category,
              title: '$projName / ${entry.$1}',
              subtitle:
                  'Untouched >${ctx.staleDaysThreshold} days inside opted-in project root',
              paths: [target],
              sizeBytes: size,
              safety: entry.$2,
              privilege: PrivilegeLevel.user,
              lastUsedAt: mod,
              reason: entry.$3,
              tags: const ['Stale Project'],
            ),
          );
        }
      }
    }

    return items;
  }
}
