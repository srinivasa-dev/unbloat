import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../app_constants.dart';
import '../models/cleanup_item.dart';

class NativeActionResult {
  const NativeActionResult({required this.ok, this.error, this.trashedPath});

  final bool ok;
  final String? error;
  final String? trashedPath;
}

class NativeBridgeClient {
  NativeBridgeClient({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(AppConstants.nativeChannelName);

  final MethodChannel _channel;

  Future<bool> checkFullDiskAccess() async {
    try {
      final result = await _channel.invokeMethod<bool>('checkFullDiskAccess');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openFullDiskAccessSettings() async {
    try {
      return await _channel.invokeMethod<bool>('openFullDiskAccessSettings') ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<String> getAppBundlePath() async {
    try {
      final path = await _channel.invokeMethod<String>('getAppBundlePath');
      if (path != null && path.isNotEmpty) return path;
    } catch (_) {}
    if (Platform.isMacOS) {
      final exe = Platform.resolvedExecutable;
      final marker = '.app/';
      final idx = exe.indexOf(marker);
      if (idx != -1) {
        return exe.substring(0, idx + 4);
      }
    }
    return '/Applications/Unbloat.app';
  }

  Future<bool> revealAppInFinder() async {
    try {
      return await _channel.invokeMethod<bool>('revealAppInFinder') ?? false;
    } catch (_) {
      final path = await getAppBundlePath();
      return revealInFinder(path);
    }
  }

  Future<void> openUrl(String url) async {
    try {
      await _channel.invokeMethod<bool>('openUrl', {'url': url});
    } catch (_) {
      if (Platform.isMacOS) {
        await Process.run('open', [url]);
      }
    }
  }

  Future<bool> revealInFinder(String path) async {
    try {
      return await _channel.invokeMethod<bool>('revealInFinder', {
            'path': path,
          }) ??
          false;
    } catch (_) {
      if (Platform.isMacOS) {
        final r = await Process.run('open', ['-R', path]);
        return r.exitCode == 0;
      }
      return false;
    }
  }

  Future<NativeActionResult> moveToTrash(String path) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'moveToTrash',
        {'path': path},
      );
      return NativeActionResult(
        ok: res?['ok'] == true,
        error: res?['error'] as String?,
        trashedPath: res?['trashedPath'] as String?,
      );
    } on PlatformException catch (e) {
      return NativeActionResult(ok: false, error: e.message ?? e.code);
    } on MissingPluginException {
      return const NativeActionResult(
        ok: false,
        error: 'Native Trash bridge unavailable in this environment.',
      );
    }
  }

  Future<DiskSpaceInfo> getDiskSpace([
    String path = '/System/Volumes/Data',
  ]) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'getDiskSpace',
        {'path': path},
      );
      if (res != null) {
        return DiskSpaceInfo(
          totalBytes: (res['totalBytes'] as num?)?.toInt() ?? 0,
          usedBytes: (res['usedBytes'] as num?)?.toInt() ?? 0,
          availableBytes: (res['availableBytes'] as num?)?.toInt() ?? 0,
        );
      }
    } catch (_) {}
    return DiskService.dfDiskSpace(path);
  }

  Future<NativeActionResult> runPrivilegedCommand({
    required String commandId,
    required String targetPath,
  }) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'runPrivilegedCommand',
        {'commandId': commandId, 'targetPath': targetPath},
      );
      return NativeActionResult(
        ok: res?['ok'] == true,
        error: res?['error'] as String?,
      );
    } on PlatformException catch (e) {
      return NativeActionResult(ok: false, error: e.message ?? e.code);
    } on MissingPluginException {
      return const NativeActionResult(
        ok: false,
        error: 'Native admin helper unavailable. Copy the Terminal command instead.',
      );
    }
  }
}

class DiskService {
  const DiskService();

  static String get homeDir => Platform.environment['HOME'] ?? '';

  static String expandHome(String input) {
    if (input == '~') return homeDir;
    if (input.startsWith('~/')) {
      return p.join(homeDir, input.substring(2));
    }
    return input;
  }

  static String collapseHome(String input) {
    final home = homeDir;
    if (home.isNotEmpty && input.startsWith(home)) {
      final rest = input.substring(home.length);
      return rest.isEmpty ? '~' : '~$rest';
    }
    return input;
  }

  static bool isSipProtected(String path) {
    final normalized = p.normalize(path);
    return normalized == '/' ||
        normalized == '/System' ||
        normalized.startsWith('/System/') ||
        normalized == '/usr' ||
        normalized.startsWith('/usr/bin') ||
        normalized.startsWith('/usr/lib') ||
        normalized == '/bin' ||
        normalized.startsWith('/bin/') ||
        normalized == '/sbin' ||
        normalized.startsWith('/sbin/');
  }

  static Future<DiskSpaceInfo> dfDiskSpace([
    String mountPath = '/System/Volumes/Data',
  ]) async {
    try {
      final result = await Process.run('df', [
        '-k',
        mountPath,
      ]).timeout(const Duration(seconds: 4));
      if (result.exitCode != 0) return DiskSpaceInfo.empty;
      final lines = (result.stdout as String).trim().split('\n');
      if (lines.length < 2) return DiskSpaceInfo.empty;
      final cols = lines[1].trim().split(RegExp(r'\s+'));
      if (cols.length < 4) return DiskSpaceInfo.empty;
      final total = (int.tryParse(cols[1]) ?? 0) * 1024;
      final used = (int.tryParse(cols[2]) ?? 0) * 1024;
      final avail = (int.tryParse(cols[3]) ?? 0) * 1024;
      return DiskSpaceInfo(
        totalBytes: total,
        usedBytes: used,
        availableBytes: avail,
      );
    } catch (_) {
      return DiskSpaceInfo.empty;
    }
  }

  /// Fast directory size using `du -sk` with a strict timeout.
  /// Returns 0 if missing or inaccessible.
  Future<int> getSizeBytes(
    String rawPath, {
    Duration timeout = const Duration(seconds: 8),
  }) async {
    final path = expandHome(rawPath);
    final type = FileSystemEntity.typeSync(path, followLinks: false);
    if (type == FileSystemEntityType.notFound) return 0;
    if (type == FileSystemEntityType.file) {
      try {
        return File(path).lengthSync();
      } catch (_) {
        return 0;
      }
    }
    try {
      final result = await Process.run('du', ['-sk', path]).timeout(timeout);
      final out = (result.stdout as String).trim();
      if (out.isEmpty) return 0;
      final firstToken = out.split(RegExp(r'\s+')).first;
      final kb = int.tryParse(firstToken);
      if (kb == null) return 0;
      return kb * 1024;
    } catch (_) {
      return 0;
    }
  }

  Future<DateTime?> getLastModified(String rawPath) async {
    final path = expandHome(rawPath);
    try {
      final stat = await FileStat.stat(path);
      if (stat.type == FileSystemEntityType.notFound) return null;
      return stat.modified;
    } catch (_) {
      return null;
    }
  }

  Future<bool> exists(String rawPath) async {
    final path = expandHome(rawPath);
    return FileSystemEntity.typeSync(path, followLinks: false) !=
        FileSystemEntityType.notFound;
  }

  Future<bool> isReadable(String rawPath) async {
    final path = expandHome(rawPath);
    try {
      final type = FileSystemEntity.typeSync(path, followLinks: false);
      if (type == FileSystemEntityType.directory) {
        Directory(path).listSync();
      } else if (type == FileSystemEntityType.file) {
        final raf = File(path).openSync();
        raf.closeSync();
      }
      return true;
    } on FileSystemException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<List<FileSystemEntity>> safeListDir(String rawPath) async {
    final path = expandHome(rawPath);
    try {
      final dir = Directory(path);
      if (!dir.existsSync()) return const [];
      return dir.listSync(followLinks: false);
    } catch (_) {
      return const [];
    }
  }

  Future<String?> runTool(
    String executable,
    List<String> args, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    try {
      final result = await Process.run(executable, args).timeout(timeout);
      if (result.exitCode != 0) return null;
      return result.stdout as String;
    } catch (_) {
      return null;
    }
  }

  Future<String?> readPlistKey(String plistPath, String key) async {
    final path = expandHome(plistPath);
    if (!File(path).existsSync()) return null;
    final out = await runTool('/usr/libexec/PlistBuddy', [
      '-c',
      'Print :$key',
      path,
    ]);
    return out?.trim();
  }
}
