import 'package:flutter/services.dart';

import '../app_constants.dart';

class UpdateInfo {
  const UpdateInfo({
    required this.version,
    required this.tagName,
    required this.releaseNotes,
    required this.dmgUrl,
    required this.sha256Url,
    required this.releasePageUrl,
    this.expectedSha256 = '',
  });

  final String version;
  final String tagName;
  final String releaseNotes;
  final String dmgUrl;
  final String sha256Url;
  final String releasePageUrl;
  final String expectedSha256;

  static UpdateInfo? fromManifestJson(Map<String, dynamic> json) {
    final version = (json['version'] as String?)?.trim() ?? '';
    final dmgUrl = (json['dmgUrl'] as String?)?.trim() ?? '';
    if (version.isEmpty || dmgUrl.isEmpty || !isAllowedUpdateUrl(dmgUrl)) {
      return null;
    }
    return UpdateInfo(
      version: _stripPrefix(version),
      tagName: (json['tag'] as String?)?.trim() ?? 'v${_stripPrefix(version)}',
      releaseNotes: (json['notes'] as String?)?.trim() ?? '',
      dmgUrl: dmgUrl,
      sha256Url: (json['sha256Url'] as String?)?.trim() ?? '',
      expectedSha256: (json['sha256'] as String?)?.trim() ?? '',
      releasePageUrl:
          (json['releasePageUrl'] as String?)?.trim() ??
          AppConstants.releasesUrl,
    );
  }

  static UpdateInfo? fromGitHubReleaseJson(Map<String, dynamic> json) {
    final tag = (json['tag_name'] as String?)?.trim() ?? '';
    final version = _stripPrefix(tag);
    if (version.isEmpty) return null;

    final assets = (json['assets'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .toList();
    String dmgUrl = '';
    String sha256Url = '';
    for (final asset in assets) {
      final name = ((asset['name'] as String?) ?? '').toLowerCase();
      final url = (asset['browser_download_url'] as String?)?.trim() ?? '';
      if (name.endsWith('.dmg') && dmgUrl.isEmpty && isAllowedUpdateUrl(url)) {
        dmgUrl = url;
      } else if (name == 'sha256sums.txt' && isAllowedUpdateUrl(url)) {
        sha256Url = url;
      }
    }
    if (dmgUrl.isEmpty) {
      dmgUrl =
          '${AppConstants.repoUrl}/raw/main/releases/v$version/Unbloat-v$version-macOS.dmg';
    }
    if (sha256Url.isEmpty) {
      sha256Url =
          '${AppConstants.repoUrl}/raw/main/releases/v$version/SHA256SUMS.txt';
    }
    return UpdateInfo(
      version: version,
      tagName: tag.isEmpty ? 'v$version' : tag,
      releaseNotes: (json['body'] as String?)?.trim() ?? '',
      dmgUrl: dmgUrl,
      sha256Url: sha256Url,
      releasePageUrl:
          (json['html_url'] as String?)?.trim() ?? AppConstants.releasesUrl,
    );
  }
}

class UpdateCheckResult {
  const UpdateCheckResult({
    required this.ok,
    this.update,
    this.latestVersion,
    this.error,
  });

  final bool ok;
  final UpdateInfo? update;
  final String? latestVersion;
  final String? error;

  bool get hasUpdate => update != null;
}

class UpdateProgress {
  const UpdateProgress({
    required this.stage,
    required this.fraction,
    required this.message,
  });

  final String stage;
  final double fraction;
  final String message;
}

class UpdateInstallResult {
  const UpdateInstallResult({
    required this.ok,
    this.autoRelaunch = false,
    this.manualDmgPath,
    this.error,
  });

  final bool ok;
  final bool autoRelaunch;
  final String? manualDmgPath;
  final String? error;
}

const Set<String> _allowedHosts = {
  'github.com',
  'raw.githubusercontent.com',
  'objects.githubusercontent.com',
  'release-assets.githubusercontent.com',
  'api.github.com',
};

bool isAllowedUpdateUrl(String rawUrl) {
  final uri = Uri.tryParse(rawUrl);
  if (uri == null || uri.scheme.toLowerCase() != 'https') return false;
  return _allowedHosts.contains(uri.host.toLowerCase());
}

String _stripPrefix(String v) =>
    v.startsWith('v') || v.startsWith('V') ? v.substring(1) : v;

/// Compares semantic versions like `0.1.0` vs `0.2.0` (ignores pre-release tags).
bool isNewerVersion(String current, String candidate) {
  final curParts = _parseCoreVersion(current);
  final candParts = _parseCoreVersion(candidate);
  if (curParts == null || candParts == null) return false;
  // Ignore pre-release candidates such as 0.3.0-beta.1.
  if (_stripPrefix(candidate.trim()).contains('-')) return false;

  for (var i = 0; i < 3; i++) {
    if (candParts[i] != curParts[i]) {
      return candParts[i] > curParts[i];
    }
  }
  return false;
}

List<int>? _parseCoreVersion(String raw) {
  final cleaned = _stripPrefix(raw.trim()).split('+').first.split('-').first;
  final segments = cleaned.split('.');
  if (segments.isEmpty || segments.length > 3) return null;
  final out = <int>[0, 0, 0];
  for (var i = 0; i < segments.length; i++) {
    final parsed = int.tryParse(segments[i]);
    if (parsed == null || parsed < 0) return null;
    out[i] = parsed;
  }
  return out;
}

class UpdateService {
  UpdateService({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(AppConstants.nativeChannelName);

  final MethodChannel _channel;

  Future<UpdateCheckResult> checkForUpdate({
    String currentVersion = AppConstants.version,
  }) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'checkForUpdate',
        {
          'manifestUrl': AppConstants.latestManifestUrl,
          'apiUrl': AppConstants.latestReleaseApiUrl,
        },
      );
      if (res == null || res['ok'] != true) {
        return UpdateCheckResult(
          ok: false,
          error: (res?['error'] as String?) ?? 'Could not check for updates.',
        );
      }

      final source = res['source'] as String? ?? '';
      final rawPayload = res['payload'];
      final payload = rawPayload is Map
          ? Map<String, dynamic>.from(rawPayload)
          : <String, dynamic>{};

      final parsed = source == 'manifest'
          ? UpdateInfo.fromManifestJson(payload)
          : UpdateInfo.fromGitHubReleaseJson(payload);

      if (parsed == null) {
        return const UpdateCheckResult(
          ok: false,
          error: 'Update metadata was invalid or pointed to an untrusted host.',
        );
      }

      return UpdateCheckResult(
        ok: true,
        latestVersion: parsed.version,
        update: isNewerVersion(currentVersion, parsed.version) ? parsed : null,
      );
    } on MissingPluginException {
      return const UpdateCheckResult(
        ok: false,
        error: 'Native update bridge is unavailable in this environment.',
      );
    } on PlatformException catch (e) {
      return UpdateCheckResult(ok: false, error: e.message ?? e.code);
    }
  }

  Future<UpdateInstallResult> downloadAndInstall(
    UpdateInfo info, {
    required void Function(UpdateProgress progress) onProgress,
  }) async {
    if (!isAllowedUpdateUrl(info.dmgUrl)) {
      return const UpdateInstallResult(
        ok: false,
        error: 'Blocked untrusted download host.',
      );
    }

    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onUpdateProgress' && call.arguments is Map) {
        final args = Map<String, dynamic>.from(call.arguments as Map);
        onProgress(
          UpdateProgress(
            stage: args['stage'] as String? ?? 'downloading',
            fraction: (args['fraction'] as num?)?.toDouble() ?? 0,
            message: args['message'] as String? ?? '',
          ),
        );
      }
    });

    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'downloadAndInstallUpdate',
        {
          'dmgUrl': info.dmgUrl,
          'sha256Url': info.sha256Url,
          'expectedSha256': info.expectedSha256,
        },
      );
      if (res == null || res['ok'] != true) {
        return UpdateInstallResult(
          ok: false,
          error: (res?['error'] as String?) ?? 'Update download failed.',
        );
      }
      return UpdateInstallResult(
        ok: true,
        autoRelaunch: res['autoRelaunch'] == true,
        manualDmgPath: res['manualDmgPath'] as String?,
      );
    } on MissingPluginException {
      return const UpdateInstallResult(
        ok: false,
        error: 'Native update installer is unavailable in this environment.',
      );
    } on PlatformException catch (e) {
      return UpdateInstallResult(ok: false, error: e.message ?? e.code);
    } finally {
      _channel.setMethodCallHandler(null);
    }
  }
}
