import 'package:flutter_test/flutter_test.dart';
import 'package:unbloat/core/services/project_guard.dart';

void main() {
  group('ProjectGuard parsers', () {
    test('extracts Gradle wrapper versions from gradle-wrapper.properties', () {
      const sample = '''
distributionBase=GRADLE_USER_HOME
distributionUrl=https\\://services.gradle.org/distributions/gradle-8.14-all.zip
''';
      expect(
        ProjectGuard.parseGradleVersionsFromProperties(sample),
        equals({'8.14'}),
      );
    });

    test('extracts Flutter default ndkVersion from Kotlin and Groovy', () {
      const kt = 'val ndkVersion: String = "27.0.12077973"';
      const gradle = 'ndkVersion = "26.3.11579264"';
      expect(
        ProjectGuard.parseFlutterDefaultNdk(kt),
        equals({'27.0.12077973'}),
      );
      expect(
        ProjectGuard.parseFlutterDefaultNdk(gradle),
        equals({'26.3.11579264'}),
      );
    });

    test('parses .nvmrc node version with or without v prefix', () {
      expect(
        ProjectGuard.parseNodeVersionText('v22.11.0\n'),
        equals({'22.11.0'}),
      );
      expect(ProjectGuard.parseNodeVersionText('20'), equals({'20'}));
      expect(ProjectGuard.parseNodeVersionText('lts/*'), isEmpty);
    });

    test('parses AVD image.sysdir.1 stripping trailing slash', () {
      const ini =
          'image.sysdir.1=system-images/android-35/google_apis_playstore/arm64-v8a/';
      expect(
        ProjectGuard.parseAvdSysdir(ini),
        equals({'system-images/android-35/google_apis_playstore/arm64-v8a'}),
      );
    });
  });
}
