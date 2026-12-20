import 'dart:io';

import 'package:path/path.dart' as p;

import '../app_constants.dart';
import 'disk_service.dart';

class ActiveVersionSnapshot {
  const ActiveVersionSnapshot({
    this.gradleVersions = const {},
    this.ndkVersions = const {},
    this.nodeVersions = const {},
    this.avdSystemImages = const {},
    this.installedAndroidStudioBuild,
    this.projectCount = 0,
  });

  final Set<String> gradleVersions;
  final Set<String> ndkVersions;
  final Set<String> nodeVersions;
  final Set<String> avdSystemImages;
  final String? installedAndroidStudioBuild;
  final int projectCount;

  static const empty = ActiveVersionSnapshot();
}

/// Inspects user-approved project roots and installed SDK configs so Unbloat
/// locks active Gradle, NDK, Node, and Android Studio versions automatically.
class ProjectGuard {
  ProjectGuard({DiskService? disk}) : _disk = disk ?? const DiskService();

  final DiskService _disk;

  static List<String> discoverDefaultProjectRoots([String? homeOverride]) {
    final home = homeOverride ?? DiskService.homeDir;
    if (home.isEmpty) return const [];
    final found = <String>[];
    for (final name in AppConstants.candidateProjectFolders) {
      final candidate = p.join(home, name);
      if (Directory(candidate).existsSync()) {
        found.add(candidate);
      }
    }
    return found;
  }

  static Set<String> parseGradleVersionsFromProperties(String content) {
    final out = <String>{};
    final regex = RegExp(
      r'gradle-([0-9]+\.[0-9]+(?:\.[0-9]+)?)-(?:all|bin)\.zip',
    );
    for (final match in regex.allMatches(content)) {
      final v = match.group(1);
      if (v != null && v.isNotEmpty) out.add(v);
    }
    return out;
  }

  static Set<String> parseFlutterDefaultNdk(String content) {
    final out = <String>{};
    final regex = RegExp(r'ndkVersion(?:\s*:\s*String)?\s*=\s*"([0-9.]+)"');
    for (final match in regex.allMatches(content)) {
      final v = match.group(1);
      if (v != null && v.isNotEmpty) out.add(v);
    }
    return out;
  }

  static Set<String> parseNodeVersionText(String content) {
    final out = <String>{};
    final trimmed = content.trim().replaceFirst(RegExp(r'^v'), '');
    if (RegExp(r'^[0-9]+(\.[0-9]+){0,2}$').hasMatch(trimmed)) {
      out.add(trimmed);
    }
    return out;
  }

  static Set<String> parseAvdSysdir(String configIniContent) {
    final out = <String>{};
    final regex = RegExp(r'image\.sysdir\.1\s*=\s*(.+)');
    for (final match in regex.allMatches(configIniContent)) {
      var val = match.group(1)?.trim() ?? '';
      while (val.endsWith('/')) {
        val = val.substring(0, val.length - 1);
      }
      if (val.isNotEmpty) out.add(val);
    }
    return out;
  }

  Future<ActiveVersionSnapshot> analyze({
    required List<String> projectRoots,
    String? homeOverride,
  }) async {
    final home = homeOverride ?? DiskService.homeDir;
    final gradle = <String>{};
    final ndks = <String>{};
    final nodes = <String>{};
    final sysImages = <String>{};
    var projectCount = 0;

    // 1. Detect Flutter's default NDK version if installed.
    final flutterCandidates = [
      p.join(home, 'development/flutter'),
      p.join(home, 'flutter'),
      '/opt/homebrew/share/flutter',
    ];
    for (final root in flutterCandidates) {
      final extFiles = [
        p.join(
          root,
          'packages/flutter_tools/gradle/src/main/kotlin/FlutterExtension.kt',
        ),
        p.join(
          root,
          'packages/flutter_tools/gradle/bin/main/FlutterExtension.kt',
        ),
        p.join(
          root,
          'packages/flutter_tools/gradle/src/main/groovy/flutter.groovy',
        ),
      ];
      for (final filePath in extFiles) {
        final f = File(filePath);
        if (f.existsSync()) {
          try {
            ndks.addAll(parseFlutterDefaultNdk(f.readAsStringSync()));
          } catch (_) {}
        }
      }
    }

    // 2. Parse user-approved project roots (up to depth 2 to stay fast).
    for (final root in projectRoots) {
      final dir = Directory(DiskService.expandHome(root));
      if (!dir.existsSync()) continue;
      List<FileSystemEntity> children;
      try {
        children = dir.listSync(followLinks: false);
      } catch (_) {
        continue;
      }
      for (final child in children) {
        if (child is! Directory) continue;
        final name = p.basename(child.path);
        if (name.startsWith('.')) continue;
        projectCount++;

        for (final rel in const [
          'android/gradle/wrapper/gradle-wrapper.properties',
          'gradle/wrapper/gradle-wrapper.properties',
        ]) {
          final f = File(p.join(child.path, rel));
          if (f.existsSync()) {
            try {
              gradle.addAll(
                parseGradleVersionsFromProperties(f.readAsStringSync()),
              );
            } catch (_) {}
          }
        }

        for (final rel in const [
          'android/app/build.gradle.kts',
          'android/app/build.gradle',
          'app/build.gradle.kts',
          'app/build.gradle',
        ]) {
          final f = File(p.join(child.path, rel));
          if (f.existsSync()) {
            try {
              ndks.addAll(parseFlutterDefaultNdk(f.readAsStringSync()));
            } catch (_) {}
          }
        }

        for (final rel in const ['.nvmrc', '.node-version']) {
          final f = File(p.join(child.path, rel));
          if (f.existsSync()) {
            try {
              nodes.addAll(parseNodeVersionText(f.readAsStringSync()));
            } catch (_) {}
          }
        }
      }
    }

    // 3. Parse AVD config.ini files to protect active Android system images.
    final avdDir = Directory(p.join(home, '.android/avd'));
    if (avdDir.existsSync()) {
      try {
        for (final entry in avdDir.listSync(followLinks: false)) {
          if (entry is Directory && entry.path.endsWith('.avd')) {
            final cfg = File(p.join(entry.path, 'config.ini'));
            if (cfg.existsSync()) {
              sysImages.addAll(parseAvdSysdir(cfg.readAsStringSync()));
            }
          }
        }
      } catch (_) {}
    }

    // 4. Detect currently installed Android Studio build version.
    final studioBuild = await _disk.readPlistKey(
      '/Applications/Android Studio.app/Contents/Info.plist',
      'CFBundleVersion',
    );

    return ActiveVersionSnapshot(
      gradleVersions: gradle,
      ndkVersions: ndks,
      nodeVersions: nodes,
      avdSystemImages: sysImages,
      installedAndroidStudioBuild: studioBuild,
      projectCount: projectCount,
    );
  }
}
