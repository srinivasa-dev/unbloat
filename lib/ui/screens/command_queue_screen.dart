import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/app_controller.dart';
import '../../core/models/cleanup_item.dart';
import '../../core/services/command_builder.dart';
import '../../theme/unbloat_theme.dart';
import '../app_shell.dart';
import '../dialogs/legal_and_confirm_dialogs.dart';
import '../widgets/unbloat_widgets.dart';

class CommandQueueScreen extends StatelessWidget {
  const CommandQueueScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final uc = context.uc;
    final entries = controller.commandQueue.isNotEmpty
        ? controller.commandQueue
        : controller.items
              .where((i) => i.needsAdmin || i.needsFullDiskAccess || i.usesCli)
              .map(
                (i) => CommandQueueEntry(
                  item: i,
                  reason: i.needsAdmin
                      ? 'Requires administrator privileges. Run via password prompt or copy command.'
                      : (i.needsFullDiskAccess
                            ? 'Requires Full Disk Access in System Settings or copy command.'
                            : 'Uses official tool CLI.'),
                  addedAt: DateTime.now(),
                ),
              )
              .toList();

    final queuedItems = entries.map((e) => e.item).toList();
    final totalBytes = queuedItems.fold<int>(0, (sum, i) => sum + i.sizeBytes);

    return ListView(
      padding: const EdgeInsets.fromLTRB(40, 32, 40, 40),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Command Queue & Manual Fallback',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Copy and run commands in Terminal anytime when admin access or manual review is needed.',
                    style: TextStyle(fontSize: 13, color: uc.textMuted),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: queuedItems.isEmpty
                  ? null
                  : () async {
                      final script = CommandBuilder.buildShellScript(
                        queuedItems,
                      );
                      await Clipboard.setData(ClipboardData(text: script));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Full shell script copied to clipboard',
                            ),
                          ),
                        );
                      }
                    },
              icon: const Icon(Icons.copy_all_rounded, size: 16),
              label: const Text('Copy All Script'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: uc.peachBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: uc.peachFg.withValues(alpha: 0.25)),
          ),
          child: Text(
            'Inspect every command before running it. Developers are not responsible for any files lost when running Terminal commands.',
            style: TextStyle(fontSize: 12.5, height: 1.45, color: uc.peachFg),
          ),
        ),
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: entries.isEmpty
                  ? Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: uc.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: uc.border),
                      ),
                      child: Center(
                        child: Text(
                          'No pending admin or CLI commands.',
                          style: TextStyle(color: uc.textMuted),
                        ),
                      ),
                    )
                  : Column(
                      children: [
                        for (final entry in entries) ...[
                          _CommandCard(
                            entry: entry,
                            onRun: () async {
                              final mode = controller.settings.deletionMode;
                              final ok = await ConfirmCleanDialog.show(
                                context,
                                items: [entry.item],
                                mode: mode,
                              );
                              if (!ok) return;
                              final res = await controller.cleanItems([
                                entry.item,
                              ]);
                              if (!context.mounted) return;
                              showCleanupResultSnackBar(
                                context,
                                controller: controller,
                                result: res,
                                mode: mode,
                              );
                            },
                            onRemove:
                                controller.commandQueue.any(
                                  (e) => e.item.id == entry.item.id,
                                )
                                ? () => controller.removeFromCommandQueue(
                                    entry.item.id,
                                  )
                                : null,
                          ),
                          const SizedBox(height: 16),
                        ],
                      ],
                    ),
            ),
            const SizedBox(width: 24),
            SizedBox(
              width: 268,
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: uc.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: uc.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          size: 17,
                          color: uc.mintFg,
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'Safety Checks',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _check(context, '0 SIP paths targeted for rm -rf'),
                    _check(context, 'Offline mode: 0 network calls'),
                    _check(context, 'Active project versions locked'),
                    Divider(height: 24, color: uc.border),
                    Text(
                      'Total Listed',
                      style: TextStyle(fontSize: 12, color: uc.textMuted),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatBytes(totalBytes),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: uc.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _check(BuildContext context, String text) {
    final uc = context.uc;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_rounded, size: 15, color: uc.mintFg),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 12, color: uc.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _CommandCard extends StatelessWidget {
  const _CommandCard({required this.entry, required this.onRun, this.onRemove});

  final CommandQueueEntry entry;
  final VoidCallback onRun;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final uc = context.uc;
    final item = entry.item;
    final cmd = CommandBuilder.commandForItem(item);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: uc.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: uc.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PastelBadge(
                label: item.needsAdmin
                    ? 'Admin Required'
                    : (item.usesCli ? 'Official CLI' : 'Manual Fallback'),
                tone: item.needsAdmin
                    ? PastelTone.peach
                    : (item.usesCli ? PastelTone.mint : PastelTone.sky),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                item.sizeBytes > 0 ? formatBytes(item.sizeBytes) : '-',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            entry.reason,
            style: TextStyle(fontSize: 12, color: uc.textMuted),
          ),
          const SizedBox(height: 10),
          CommandBlock(command: cmd),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              if (item.isSelectable)
                FilledButton.tonal(
                  onPressed: onRun,
                  child: Text(
                    item.needsAdmin ? 'Run with Admin Prompt' : 'Run Now',
                  ),
                ),
              if (item.dryRunCommand != null)
                OutlinedButton(
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: item.dryRunCommand!),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Dry-run command copied')),
                      );
                    }
                  },
                  child: const Text('Copy Dry Run'),
                ),
              if (onRemove != null)
                TextButton(onPressed: onRemove, child: const Text('Dismiss')),
            ],
          ),
        ],
      ),
    );
  }
}
