import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:unbloat/core/models/cleanup_item.dart';
import 'package:unbloat/core/services/disk_service.dart';
import 'package:unbloat/scanners/ios_scanner.dart';

void main() {
  group('IosScanner.parseSimctlRuntimesJson', () {
    test('parses multiple runtimes including lastUsedAt and paths', () {
      final fixture = jsonEncode({
        '2863B8EF-FD04-4A92-8D5A-2F91A1C5C502': {
          'version': '18.2',
          'build': '22C150',
          'platformIdentifier': 'com.apple.platform.iphonesimulator',
          'sizeBytes': 8706942096,
          'path': '/Library/Developer/CoreSimulator/Cryptex/Images/bundle/foo/Restore/a.dmg',
        },
        '424B94E8-6002-4B96-8123-DEE93DBB075C': {
          'version': '26.4.1',
          'build': '23E254a',
          'platformIdentifier': 'com.apple.platform.iphonesimulator',
          'sizeBytes': 8482560409,
          'path': '/System/Library/AssetsV2/com_apple_MobileAsset_iOSSimulatorRuntime/abc.asset/AssetData/Restore/b.dmg',
          'lastUsedAt': '2026-05-05T12:55:55Z',
        },
      });

      final parsed = IosScanner.parseSimctlRuntimesJson(fixture);
      expect(parsed, hasLength(2));
      expect(parsed.first.build, '22C150');
      expect(parsed.first.lastUsedAt, isNull);
      expect(parsed.last.version, '26.4.1');
      expect(parsed.last.lastUsedAt, isNotNull);
    });

    test('returns empty list on non-map JSON', () {
      expect(IosScanner.parseSimctlRuntimesJson('[]'), isEmpty);
    });
  });

  group('IosScanner.detectAssetsV2Duplicates', () {
    test('flags unmounted .asset duplicate copies by matching build number', () async {
      final tmp = Directory.systemTemp.createTempSync('unbloat_ios_dup_');
      addTearDown(() => tmp.deleteSync(recursive: true));

      final dupAsset = Directory(p.join(tmp.path, 'dup.asset'))..createSync();
      File(p.join(dupAsset.path, 'Info.plist')).writeAsStringSync('''
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>MobileAssetProperties</key>
  <dict><key>Build</key><string>22C150</string></dict>
</dict></plist>
''');
      File(p.join(dupAsset.path, 'payload.dmg'))
          .writeAsBytesSync(List<int>.filled(4096, 1));

      final runtimes = const [
        ParsedSimRuntime(
          uuid: 'id-1',
          version: '18.2',
          build: '22C150',
          platformIdentifier: 'com.apple.platform.iphonesimulator',
          sizeBytes: 8000,
          path:
              '/Library/Developer/CoreSimulator/Cryptex/Images/bundle/x/a.dmg',
        ),
      ];

      final dups = await IosScanner.detectAssetsV2Duplicates(
        disk: const DiskService(),
        runtimes: runtimes,
        assetsRoot: tmp.path,
      );
      expect(dups.containsKey('22C150'), isTrue);
      expect(dups['22C150']!, greaterThan(0));
    });
  });

  group('formatBytes', () {
    test('formats decimal GB/MB cleanly', () {
      expect(formatBytes(0), '0 B');
      expect(formatBytes(1500), '2 KB');
      expect(formatBytes(2500000000), '2.5 GB');
      expect(formatBytes(118400000000), '118 GB');
    });
  });
}
