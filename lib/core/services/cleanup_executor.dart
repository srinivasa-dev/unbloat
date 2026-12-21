import 'dart:io';

import '../models/cleanup_item.dart';
import 'disk_service.dart';
import 'settings_store.dart';

typedef CliRunner = Future<ProcessResult> Function(
  String executable,
  List<String> args,
);

class CleanupExecutor {
  CleanupExecutor({
    required NativeBridgeClient nativeBridge,
    required this._settingsStore,
    CliRunner? cliRunner,
  }) : _native = nativeBridge,
       _cliRunner = cliRunner ?? Process.run;

  final NativeBridgeClient _native;
  final SettingsStore _settingsStore;
  final CliRunner _cliRunner;

  Future<CleanupBatchResult> execute({
    required List<CleanupItem> items,
    required DeletionMode mode,
  }) async {
    final beforeSpace = await _native.getDiskSpace();
    var succeeded = 0;
    var estimatedFreed = 0;
    final queued = <CommandQueueEntry>[];
    final errors = <String>[];

    for (final item in items) {
      if (!item.isSelectable) {
        queued.add(
          CommandQueueEntry(
            item: item,
            reason: 'Item is protected or system-managed.',
            addedAt: DateTime.now(),
          ),
        );
        continue;
      }

      NativeActionResult outcome;
      String modeLabel = mode.name;

      if (item.privilege == PrivilegeLevel.fullDiskAccess) {
        final hasFda = await _native.checkFullDiskAccess();
        if (!hasFda) {
          outcome = const NativeActionResult(
            ok: false,
            error: 'Full Disk Access required. Grant it in System Settings or copy the command.',
          );
        } else {
          outcome = await _deletePaths(item.paths, mode);
        }
      } else if (item.privilege == PrivilegeLevel.admin) {
        if (item.adminCommandId != null && item.paths.isNotEmpty) {
          modeLabel = 'admin';
          outcome = await _native.runPrivilegedCommand(
            commandId: item.adminCommandId!,
            targetPath: DiskService.expandHome(item.paths.first),
          );
        } else {
          outcome = const NativeActionResult(
            ok: false,
            error: 'Requires admin approval. Copy and run the sudo command in Terminal.',
          );
        }
      } else if (item.privilege == PrivilegeLevel.officialCli) {
        modeLabel = 'cli';
        outcome = await _runOfficialCli(item);
      } else {
        outcome = await _deletePaths(item.paths, mode);
      }

      if (outcome.ok) {
        succeeded++;
        estimatedFreed += item.sizeBytes;
        await _settingsStore.appendHistory(
          HistoryEntry(
            timestamp: DateTime.now(),
            title: item.title,
            categoryId: item.category.id,
            mode: modeLabel,
            estimatedBytes: item.sizeBytes,
            actualFreedBytes: item.sizeBytes,
            status: 'ok',
          ),
        );
      } else {
        final reason =
            outcome.error ?? 'Operation could not be completed automatically.';
        errors.add('${item.title}: $reason');
        queued.add(
          CommandQueueEntry(
            item: item,
            reason: reason,
            addedAt: DateTime.now(),
          ),
        );
        await _settingsStore.appendHistory(
          HistoryEntry(
            timestamp: DateTime.now(),
            title: item.title,
            categoryId: item.category.id,
            mode: modeLabel,
            estimatedBytes: item.sizeBytes,
            actualFreedBytes: 0,
            status: 'queued',
            error: reason,
          ),
        );
      }
    }

    final afterSpace = await _native.getDiskSpace();
    final delta = beforeSpace.usedBytes - afterSpace.usedBytes;
    final actualFreed = delta > 0
        ? delta
        : (mode == DeletionMode.trash ? 0 : estimatedFreed);

    return CleanupBatchResult(
      succeededCount: succeeded,
      queuedCount: queued.length,
      estimatedBytesFreed: estimatedFreed,
      actualBytesFreed: actualFreed,
      queuedEntries: queued,
      errors: errors,
    );
  }

  Future<NativeActionResult> _runOfficialCli(CleanupItem item) async {
    final exe = item.cliExecutable;
    final args = item.cliArgs;
    if (exe == null || args == null) {
      return const NativeActionResult(
        ok: false,
        error: 'Run this official CLI command manually from Command Queue.',
      );
    }
    try {
      final res = await _cliRunner(exe, args);
      if (res.exitCode == 0) {
        return const NativeActionResult(ok: true);
      }
      final stderrText = (res.stderr as String? ?? '').trim();
      return NativeActionResult(
        ok: false,
        error: stderrText.isNotEmpty
            ? stderrText
            : '$exe exited with code ${res.exitCode}',
      );
    } catch (e) {
      return NativeActionResult(ok: false, error: e.toString());
    }
  }

  Future<NativeActionResult> _deletePaths(
    List<String> paths,
    DeletionMode mode,
  ) async {
    for (final raw in paths) {
      final expanded = DiskService.expandHome(raw).trim();
      final path = expanded.length > 1 && expanded.endsWith('/')
          ? expanded.substring(0, expanded.length - 1)
          : expanded;
      if (DiskService.isSipProtected(path)) {
        return NativeActionResult(
          ok: false,
          error: 'Blocked SIP-protected path: $path',
        );
      }
      final type = FileSystemEntity.typeSync(path, followLinks: false);
      if (type == FileSystemEntityType.notFound) {
        continue;
      }
      if (mode == DeletionMode.trash) {
        final res = await _native.moveToTrash(path);
        if (!res.ok) return res;
      } else {
        try {
          if (type == FileSystemEntityType.directory) {
            await Directory(path).delete(recursive: true);
          } else {
            await File(path).delete();
          }
        } on FileSystemException catch (e) {
          return NativeActionResult(ok: false, error: e.message);
        } catch (e) {
          return NativeActionResult(ok: false, error: e.toString());
        }
      }
    }
    return const NativeActionResult(ok: true);
  }
}
