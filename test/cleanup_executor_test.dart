import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:unbloat/core/models/cleanup_item.dart';
import 'package:unbloat/core/services/cleanup_executor.dart';
import 'package:unbloat/core/services/disk_service.dart';
import 'package:unbloat/core/services/settings_store.dart';

class _FakeNativeBridge extends NativeBridgeClient {
  _FakeNativeBridge({this.trashOk = true, this.adminOk = false});

  final bool trashOk;
  final bool adminOk;
  final List<String> trashedPaths = [];

  @override
  Future<bool> checkFullDiskAccess() async => false;

  @override
  Future<DiskSpaceInfo> getDiskSpace([
    String path = '/System/Volumes/Data',
  ]) async => const DiskSpaceInfo(
    totalBytes: 500000,
    usedBytes: 300000,
    availableBytes: 200000,
  );

  @override
  Future<NativeActionResult> moveToTrash(String path) async {
    trashedPaths.add(path);
    return trashOk
        ? NativeActionResult(
            ok: true,
            trashedPath: '/.Trash/${p.basename(path)}',
          )
        : const NativeActionResult(ok: false, error: 'Permission denied');
  }

  @override
  Future<NativeActionResult> runPrivilegedCommand({
    required String commandId,
    required String targetPath,
  }) async => adminOk
      ? const NativeActionResult(ok: true)
      : const NativeActionResult(ok: false, error: 'User canceled');
}

void main() {
  test('defaults to Move to Trash and logs history', () async {
    final tmp = Directory.systemTemp.createTempSync('unbloat_exec_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final targetDir = Directory(p.join(tmp.path, 'cache_dir'))..createSync();
    final bridge = _FakeNativeBridge(trashOk: true);
    final store = SettingsStore(
      baseDirOverride: Directory(p.join(tmp.path, 'store')),
    );
    final executor = CleanupExecutor(
      nativeBridge: bridge,
      settingsStore: store,
    );

    final item = CleanupItem(
      id: 'cache_1',
      category: CleanupCategory.web,
      title: 'Test Cache',
      subtitle: 'sub',
      paths: [targetDir.path],
      sizeBytes: 1024 * 1024,
      safety: SafetyLevel.safe,
      privilege: PrivilegeLevel.user,
      reason: 'test',
    );

    final res = await executor.execute(items: [item], mode: DeletionMode.trash);
    expect(res.succeededCount, 1);
    expect(res.queuedCount, 0);
    expect(bridge.trashedPaths, [targetDir.path]);
    final history = await store.loadHistory();
    expect(history, hasLength(1));
    expect(history.first.status, 'ok');
  });

  test('falls back to Command Queue when admin auth is canceled', () async {
    final tmp = Directory.systemTemp.createTempSync('unbloat_exec_admin_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final bridge = _FakeNativeBridge(adminOk: false);
    final store = SettingsStore(baseDirOverride: tmp);
    final executor = CleanupExecutor(
      nativeBridge: bridge,
      settingsStore: store,
    );

    const item = CleanupItem(
      id: 'admin_1',
      category: CleanupCategory.ios,
      title: 'dyld Cache',
      subtitle: 'sub',
      paths: ['/Library/Developer/CoreSimulator/Caches/dyld'],
      sizeBytes: 5000000,
      safety: SafetyLevel.safe,
      privilege: PrivilegeLevel.admin,
      adminCommandId: 'clear_dir_contents',
      deleteCommand:
          'sudo rm -rf /Library/Developer/CoreSimulator/Caches/dyld/*',
      reason: 'test',
    );

    final res = await executor.execute(items: [item], mode: DeletionMode.trash);
    expect(res.succeededCount, 0);
    expect(res.queuedCount, 1);
    expect(res.queuedEntries.first.reason, contains('canceled'));
  });

  test('never deletes SIP-protected paths even in permanent mode', () async {
    final tmp = Directory.systemTemp.createTempSync('unbloat_exec_sip_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final bridge = _FakeNativeBridge();
    final store = SettingsStore(baseDirOverride: tmp);
    final executor = CleanupExecutor(
      nativeBridge: bridge,
      settingsStore: store,
    );

    const item = CleanupItem(
      id: 'sip_1',
      category: CleanupCategory.system,
      title: 'SIP Path',
      subtitle: 'sub',
      paths: ['/System/Library/AssetsV2'],
      sizeBytes: 1000,
      safety: SafetyLevel.checkFirst,
      privilege: PrivilegeLevel.user,
      reason: 'blocked test',
    );

    final res = await executor.execute(
      items: [item],
      mode: DeletionMode.permanent,
    );
    expect(res.succeededCount, 0);
    expect(res.queuedCount, 1);
    expect(res.queuedEntries.first.reason, contains('SIP'));
  });

  test('falls back to Command Queue when Move to Trash fails and strips trailing slash', () async {
    final tmp = Directory.systemTemp.createTempSync('unbloat_exec_trash_fail_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final targetDir = Directory(p.join(tmp.path, 'locked_dir'))..createSync();
    final bridge = _FakeNativeBridge(trashOk: false);
    final store = SettingsStore(baseDirOverride: tmp);
    final executor = CleanupExecutor(
      nativeBridge: bridge,
      settingsStore: store,
    );

    final item = CleanupItem(
      id: 'trash_fail_1',
      category: CleanupCategory.everydayBusiness,
      title: 'Locked Cache',
      subtitle: 'sub',
      paths: ['${targetDir.path}/'],
      sizeBytes: 2048,
      safety: SafetyLevel.safe,
      privilege: PrivilegeLevel.user,
      reason: 'locked test',
    );

    final res = await executor.execute(items: [item], mode: DeletionMode.trash);
    expect(res.succeededCount, 0);
    expect(res.queuedCount, 1);
    expect(bridge.trashedPaths, [targetDir.path]);
    expect(targetDir.existsSync(), isTrue);
    expect(res.queuedEntries.first.reason, contains('Permission denied'));
  });
}
