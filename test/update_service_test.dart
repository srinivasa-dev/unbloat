import 'package:flutter_test/flutter_test.dart';
import 'package:unbloat/core/services/update_service.dart';

void main() {
  group('isNewerVersion', () {
    test('detects newer minor and patch versions including v prefix', () {
      expect(isNewerVersion('0.1.0', '0.2.0'), isTrue);
      expect(isNewerVersion('0.2.0', 'v0.2.1'), isTrue);
      expect(isNewerVersion('0.2.9', '1.0.0'), isTrue);
    });

    test(
      'returns false for equal, older, invalid, or pre-release versions',
      () {
        expect(isNewerVersion('0.2.0', '0.2.0'), isFalse);
        expect(isNewerVersion('0.2.0', 'v0.2.0'), isFalse);
        expect(isNewerVersion('0.2.0', '0.1.9'), isFalse);
        expect(isNewerVersion('0.2.0', '0.3.0-beta.1'), isFalse);
        expect(isNewerVersion('0.2.0', 'invalid'), isFalse);
      },
    );
  });

  group('isAllowedUpdateUrl', () {
    test('allows only HTTPS GitHub hosts', () {
      expect(
        isAllowedUpdateUrl(
          'https://github.com/srinivasa-dev/unbloat/raw/main/releases/v0.2.0/Unbloat-v0.2.0-macOS.dmg',
        ),
        isTrue,
      );
      expect(
        isAllowedUpdateUrl(
          'https://raw.githubusercontent.com/srinivasa-dev/unbloat/main/releases/latest.json',
        ),
        isTrue,
      );
      expect(
        isAllowedUpdateUrl('http://github.com/srinivasa-dev/unbloat'),
        isFalse,
      );
      expect(
        isAllowedUpdateUrl('https://evil.example.com/Unbloat.dmg'),
        isFalse,
      );
    });
  });

  group('UpdateInfo parsing', () {
    test('parses static releases/latest.json manifest', () {
      final info = UpdateInfo.fromManifestJson({
        'version': '0.2.0',
        'tag': 'v0.2.0',
        'dmgUrl': 'https://github.com/srinivasa-dev/unbloat/raw/main/releases/v0.2.0/Unbloat-v0.2.0-macOS.dmg',
        'sha256Url': 'https://github.com/srinivasa-dev/unbloat/raw/main/releases/v0.2.0/SHA256SUMS.txt',
        'sha256': 'a' * 64,
        'releasePageUrl':
            'https://github.com/srinivasa-dev/unbloat/releases/tag/v0.2.0',
        'notes': 'Release notes',
      });
      expect(info, isNotNull);
      expect(info!.version, '0.2.0');
      expect(info.tagName, 'v0.2.0');
      expect(info.expectedSha256, 'a' * 64);
    });

    test('rejects manifest pointing to untrusted download host', () {
      final info = UpdateInfo.fromManifestJson({
        'version': '0.9.0',
        'dmgUrl': 'https://evil.example.com/fake.dmg',
      });
      expect(info, isNull);
    });

    test('parses GitHub Release API payload', () {
      final info = UpdateInfo.fromGitHubReleaseJson({
        'tag_name': 'v0.3.0',
        'body': 'New release',
        'html_url':
            'https://github.com/srinivasa-dev/unbloat/releases/tag/v0.3.0',
        'assets': [
          {
            'name': 'Unbloat-v0.3.0-macOS.dmg',
            'browser_download_url': 'https://github.com/srinivasa-dev/unbloat/releases/download/v0.3.0/Unbloat-v0.3.0-macOS.dmg',
          },
          {
            'name': 'SHA256SUMS.txt',
            'browser_download_url': 'https://github.com/srinivasa-dev/unbloat/releases/download/v0.3.0/SHA256SUMS.txt',
          },
        ],
      });
      expect(info, isNotNull);
      expect(info!.version, '0.3.0');
      expect(info.sha256Url, contains('SHA256SUMS.txt'));
    });
  });
}
