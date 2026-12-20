import 'dart:io';

import 'package:path/path.dart' as p;

import '../core/models/cleanup_item.dart';
import 'scanner.dart';

class AndroidScanner extends BaseScanner {
  @override
  CleanupCategory get category => CleanupCategory.android;

  @override
  Future<List<CleanupItem>> scan(ScanContext ctx) async {
    final items = <CleanupItem>[];

    // 1. AVDs
    final avdRoot = ctx.expand('~/.android/avd');
    for (final entry in await ctx.disk.safeListDir(avdRoot)) {
      if (entry is! Directory || !entry.path.endsWith('.avd')) continue;
      final size = await ctx.disk.getSizeBytes(entry.path);
      if (size < 1024 * 1024) continue;
      final iniPath = '${entry.path.substring(0, entry.path.length - 4)}.ini';
      final name = p.basenameWithoutExtension(entry.path);
      final mod = await ctx.disk.getLastModified(entry.path);
      items.add(
        CleanupItem(
          id: 'android_avd_$name',
          category: category,
          title: 'Android Emulator: $name',
          subtitle: 'AVD disk image inside ~/.android/avd',
          paths: [entry.path, if (File(iniPath).existsSync()) iniPath],
          sizeBytes: size,
          safety: SafetyLevel.checkFirst,
          privilege: PrivilegeLevel.user,
          lastUsedAt: mod,
          reason: 'Deleting removes virtual device state. Can be recreated in Android Studio.',
          tags: const ['AVD'],
        ),
      );
    }

    // 2. NDKs (protected against FlutterExtension.kt + project build.gradle*)
    final ndkRoot = ctx.expand('~/Library/Android/sdk/ndk');
    for (final entry in await ctx.disk.safeListDir(ndkRoot)) {
      if (entry is! Directory) continue;
      final ver = p.basename(entry.path);
      final size = await ctx.disk.getSizeBytes(entry.path);
      if (size < 1024 * 1024) continue;
      final isProtected = ctx.activeVersions.ndkVersions.contains(ver);
      items.add(
        CleanupItem(
          id: 'android_ndk_$ver',
          category: category,
          title: 'Android NDK $ver',
          subtitle: isProtected
              ? 'Referenced by Flutter or an active project'
              : 'Older or unreferenced NDK installation',
          paths: [entry.path],
          sizeBytes: size,
          safety: isProtected
              ? SafetyLevel.protectedKeep
              : SafetyLevel.checkFirst,
          privilege: PrivilegeLevel.user,
          reason: isProtected
              ? 'Locked because your Flutter SDK or project uses this NDK version.'
              : 'Not matched to any scanned project or Flutter default.',
          tags: [if (isProtected) 'Active', 'NDK'],
        ),
      );
    }

    // 3. System images (cross-referenced with AVDs)
    final sysImgRoot = ctx.expand('~/Library/Android/sdk/system-images');
    for (final apiDir in await ctx.disk.safeListDir(sysImgRoot)) {
      if (apiDir is! Directory) continue;
      for (final tagDir in await ctx.disk.safeListDir(apiDir.path)) {
        if (tagDir is! Directory) continue;
        for (final abiDir in await ctx.disk.safeListDir(tagDir.path)) {
          if (abiDir is! Directory) continue;
          final rel = p.relative(
            abiDir.path,
            from: ctx.expand('~/Library/Android/sdk'),
          );
          final size = await ctx.disk.getSizeBytes(abiDir.path);
          if (size < 1024 * 1024) continue;
          final isUsed = ctx.activeVersions.avdSystemImages.contains(rel);
          items.add(
            CleanupItem(
              id: 'android_sysimg_$rel',
              category: category,
              title:
                  'System Image: ${p.basename(apiDir.path)} (${p.basename(tagDir.path)})',
              subtitle: isUsed
                  ? 'Used by an existing AVD'
                  : 'Orphan image (no matching AVD)',
              paths: [abiDir.path],
              sizeBytes: size,
              safety: isUsed
                  ? SafetyLevel.protectedKeep
                  : SafetyLevel.checkFirst,
              privilege: PrivilegeLevel.user,
              reason: isUsed
                  ? 'Locked because an existing emulator references this image.'
                  : 'No local AVD references this system image.',
              tags: [if (isUsed) 'Active' else 'Orphan', 'System Image'],
            ),
          );
        }
      }
    }

    // 4. Gradle caches & wrappers (protects active project versions)
    final gradleCaches = await ctx.pathRule(
      id: 'android_gradle_caches',
      category: category,
      title: 'Gradle Caches',
      subtitle: 'Downloaded artifacts & build caches in ~/.gradle/caches',
      paths: const ['~/.gradle/caches', '~/.gradle/daemon'],
      safety: SafetyLevel.safe,
      reason: 'Gradle re-downloads dependencies on your next project build.',
      tags: const ['Gradle'],
    );
    if (gradleCaches != null) items.add(gradleCaches);

    final wrapperRoot = ctx.expand('~/.gradle/wrapper/dists');
    for (final entry in await ctx.disk.safeListDir(wrapperRoot)) {
      if (entry is! Directory) continue;
      final name = p.basename(entry.path);
      final size = await ctx.disk.getSizeBytes(entry.path);
      if (size < 10 * 1024 * 1024) continue;
      final isProtected = ctx.activeVersions.gradleVersions.any(
        (v) => name.contains('-$v-'),
      );
      items.add(
        CleanupItem(
          id: 'android_gradle_wrapper_$name',
          category: category,
          title: 'Gradle Wrapper: $name',
          subtitle: isProtected
              ? 'Used by a scanned project'
              : 'Unused wrapper distribution',
          paths: [entry.path],
          sizeBytes: size,
          safety: isProtected ? SafetyLevel.protectedKeep : SafetyLevel.safe,
          privilege: PrivilegeLevel.user,
          reason: isProtected
              ? 'Locked because one of your opted-in projects uses this Gradle version.'
              : 'No opted-in project references this wrapper version.',
          tags: [if (isProtected) 'Active', 'Gradle'],
        ),
      );
    }

    // 5. Old Android Studio leftovers (compare against installed CFBundleVersion)
    final installedBuild = ctx.activeVersions.installedAndroidStudioBuild;
    final studioRoots = [
      '~/Library/Caches/Google',
      '~/Library/Application Support/Google',
      '~/Library/Logs/Google',
    ];
    for (final sr in studioRoots) {
      for (final entry in await ctx.disk.safeListDir(ctx.expand(sr))) {
        if (entry is! Directory) continue;
        final name = p.basename(entry.path);
        if (!name.startsWith('AndroidStudio')) continue;
        final verPart = name.replaceFirst('AndroidStudio', '');
        final parts = verPart.split('.');
        final majorMinor = parts.length >= 2
            ? '${parts[0].substring(parts[0].length - 2)}${parts[1]}'
            : '';
        final isCurrent =
            installedBuild != null &&
            majorMinor.isNotEmpty &&
            installedBuild.contains('-$majorMinor');
        if (isCurrent) continue;
        final size = await ctx.disk.getSizeBytes(entry.path);
        if (size < 10 * 1024 * 1024) continue;
        items.add(
          CleanupItem(
            id: 'android_studio_old_${p.basename(sr)}_$name',
            category: category,
            title: 'Old $name (${p.basename(sr)})',
            subtitle:
                'Leftover cache/config from an older Android Studio install',
            paths: [entry.path],
            sizeBytes: size,
            safety: SafetyLevel.safe,
            privilege: PrivilegeLevel.user,
            reason: 'Superseded by your installed Android Studio version.',
            tags: const ['Android Studio'],
          ),
        );
      }
    }

    // 6. Flutter / Dart / Expo / KMP caches
    for (final spec in await Future.wait([
      ctx.pathRule(
        id: 'android_pub_cache',
        category: category,
        title: 'Dart / Flutter Pub Cache',
        subtitle: '~/.pub-cache downloaded packages',
        paths: const ['~/.pub-cache'],
        safety: SafetyLevel.safe,
        reason: 'Re-downloaded on flutter pub get.',
        tags: const ['Flutter'],
      ),
      ctx.pathRule(
        id: 'android_dart_server',
        category: category,
        title: 'Dart Analysis Server Cache',
        subtitle: '~/.dartServer incremental analysis data',
        paths: const ['~/.dartServer'],
        safety: SafetyLevel.safe,
        reason: 'Rebuilt automatically by Dart/Flutter IDE tooling.',
        tags: const ['Flutter'],
      ),
      ctx.pathRule(
        id: 'android_expo_konan',
        category: category,
        title: 'Expo & Kotlin Native Caches',
        subtitle: '~/.expo and ~/.konan caches',
        paths: const ['~/.expo', '~/.konan'],
        safety: SafetyLevel.safe,
        reason: 'Rebuildable caches for React Native / Kotlin Multiplatform.',
        tags: const ['RN', 'KMP'],
      ),
    ])) {
      if (spec != null) items.add(spec);
    }

    return items;
  }
}
