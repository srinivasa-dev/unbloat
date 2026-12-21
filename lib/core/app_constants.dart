class AppConstants {
  const AppConstants._();

  static const String appName = 'Unbloat';
  static const String bundleId = 'dev.srinivasa.unbloat';
  static const String version = '0.2.0';
  static const String buildNumber = '2';
  static const String author = 'Srinivasa Yadav';
  static const String authorUrl = 'https://srinivasa.dev';
  static const String licenseName = 'Apache License 2.0';
  static const String copyright =
      'Copyright © 2026 Srinivasa Yadav. Licensed under the Apache License, Version 2.0.';

  static const String repoUrl = 'https://github.com/srinivasa-dev/unbloat';
  static const String issuesUrl = '$repoUrl/issues';
  static const String releasesUrl = '$repoUrl/releases/latest';
  static const String latestManifestUrl =
      'https://raw.githubusercontent.com/srinivasa-dev/unbloat/main/releases/latest.json';
  static const String latestReleaseApiUrl =
      'https://api.github.com/repos/srinivasa-dev/unbloat/releases/latest';
  static const String websiteUrl = 'https://unbloat.srinivasa.dev';
  static const String privacyUrl = '$websiteUrl/privacy.html';
  static const String termsUrl = '$websiteUrl/terms.html';
  static const String disclaimerUrl = '$websiteUrl/disclaimer.html';

  /// Increment whenever legal/disclaimer wording changes meaningfully
  /// so existing users are asked to review and accept again.
  static const int disclaimerVersion = 1;

  static const String nativeChannelName = 'dev.srinivasa.unbloat/native';

  /// Default candidate project roots offered as opt-in checkboxes on first launch.
  static const List<String> candidateProjectFolders = [
    'StudioProjects',
    'Projects',
    'Developer',
    'code',
    'workspace',
    'repos',
  ];

  static const String shortDisclaimer =
      'Use at your own risk. The developer (Srinivasa Yadav) and contributors '
      'are not responsible for any files lost, broken projects, deleted saves, '
      'or system issues. By using Unbloat you accept these terms.';
}
