import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:unbloat/core/models/cleanup_item.dart';
import 'package:unbloat/core/services/disk_service.dart';
import 'package:unbloat/core/services/project_guard.dart';
import 'package:unbloat/scanners/ai_ide_scanner.dart';
import 'package:unbloat/scanners/design_scanner.dart';
import 'package:unbloat/scanners/everyday_business_scanner.dart';
import 'package:unbloat/scanners/gaming_scanner.dart';
import 'package:unbloat/scanners/scanner.dart';
import 'package:unbloat/scanners/web_scanner.dart';

void _writeMB(String path, int bytes) {
  final f = File(path)..createSync(recursive: true);
  f.writeAsBytesSync(List<int>.filled(bytes, 7));
}

void main() {
  late Directory home;
  late ScanContext ctx;

  setUp(() {
    home = Directory.systemTemp.createTempSync('unbloat_scanners_');
    ctx = ScanContext(
      disk: const DiskService(),
      activeVersions: ActiveVersionSnapshot.empty,
      projectRoots: const [],
      staleDaysThreshold: 30,
      homeOverride: home.path,
    );
  });

  tearDown(() => home.deleteSync(recursive: true));

  test('AiIdeScanner detects Codex, Antigravity, Claude Code & Ollama with safe separation', () async {
    _writeMB(p.join(home.path, '.cache/codex-runtimes/r.bin'), 2 * 1024 * 1024);
    _writeMB(
      p.join(home.path, '.gemini/antigravity-backup/b.bin'),
      2 * 1024 * 1024,
    );
    _writeMB(p.join(home.path, '.claude/cache/c.bin'), 2 * 1024 * 1024);
    _writeMB(p.join(home.path, '.ollama/models/m.bin'), 2 * 1024 * 1024);
    // Active conversations must never be flagged
    _writeMB(
      p.join(home.path, '.gemini/antigravity/conversations/active.db'),
      2 * 1024 * 1024,
    );

    final items = await AiIdeScanner().scan(ctx);
    final titles = items.map((e) => e.title).join(' | ');
    expect(titles, contains('Codex'));
    expect(titles, contains('Antigravity'));
    expect(titles, contains('Claude Code'));
    final ollama = items.firstWhere((e) => e.id == 'ai_ollama_models');
    expect(ollama.safety, SafetyLevel.checkFirst);
    expect(ollama.isDefaultSelected, isFalse);
    expect(
      items.any((e) => e.paths.any((pt) => pt.contains('conversations'))),
      isFalse,
    );
  });

  test(
    'GamingScanner flags Steam caches safely and excludes userdata saves',
    () async {
      _writeMB(
        p.join(
          home.path,
          'Library/Application Support/Steam/steamapps/shadercache/s.bin',
        ),
        2 * 1024 * 1024,
      );
      _writeMB(
        p.join(
          home.path,
          'Library/Application Support/Steam/userdata/save.dat',
        ),
        2 * 1024 * 1024,
      );
      _writeMB(
        p.join(
          home.path,
          'Library/Application Support/minecraft/saves/world.dat',
        ),
        2 * 1024 * 1024,
      );

      final items = await GamingScanner().scan(ctx);
      expect(
        items.any(
          (e) => e.id == 'gaming_steam_caches' && e.safety == SafetyLevel.safe,
        ),
        isTrue,
      );
      expect(
        items.any((e) => e.paths.any((pt) => pt.contains('userdata'))),
        isFalse,
      );
      expect(
        items.any((e) => e.paths.any((pt) => pt.contains('minecraft/saves'))),
        isFalse,
      );
    },
  );

  test('WebScanner excludes ~/.npmrc and marks npm cache safe', () async {
    _writeMB(p.join(home.path, '.npm/_cacache/a.bin'), 2 * 1024 * 1024);
    File(p.join(home.path, '.npmrc'))
        .writeAsStringSync('//registry.npmjs.org/:_authToken=SECRET');

    final items = await WebScanner().scan(ctx);
    expect(
      items.any((e) => e.id == 'web_npm_cache' && e.safety == SafetyLevel.safe),
      isTrue,
    );
    expect(
      items.any((e) => e.paths.any((pt) => pt.endsWith('.npmrc'))),
      isFalse,
    );
  });

  test(
    'DesignScanner separates Adobe caches from Auto-Save as checkFirst',
    () async {
      _writeMB(
        p.join(home.path, 'Library/Caches/Adobe/c.bin'),
        2 * 1024 * 1024,
      );
      _writeMB(
        p.join(home.path, 'Documents/Adobe/auto.prproj'),
        2 * 1024 * 1024,
      );

      final items = await DesignScanner().scan(ctx);
      expect(
        items.firstWhere((e) => e.id == 'design_adobe_cache').safety,
        SafetyLevel.safe,
      );
      expect(
        items.firstWhere((e) => e.id == 'design_adobe_autosave').safety,
        SafetyLevel.checkFirst,
      );
    },
  );

  test(
    'EverydayBusinessScanner detects Slack cache & separates Zoom recordings',
    () async {
      _writeMB(
        p.join(home.path, 'Library/Application Support/Slack/Cache/s.bin'),
        2 * 1024 * 1024,
      );
      _writeMB(
        p.join(home.path, 'Documents/Zoom/meeting.mp4'),
        2 * 1024 * 1024,
      );

      final items = await EverydayBusinessScanner().scan(ctx);
      expect(
        items.firstWhere((e) => e.id == 'everyday_slack_cache').safety,
        SafetyLevel.safe,
      );
      expect(
        items.firstWhere((e) => e.id == 'everyday_zoom_recordings').safety,
        SafetyLevel.checkFirst,
      );
    },
  );
}
