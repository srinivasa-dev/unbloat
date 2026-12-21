import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/models/cleanup_item.dart';
import '../../core/services/command_builder.dart';
import '../../theme/unbloat_theme.dart';

enum PastelTone { mint, peach, butter, lavender, sky, neutral }

class PastelBadge extends StatelessWidget {
  const PastelBadge({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
  });

  final String label;
  final PastelTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final uc = context.uc;
    final (bg, fg) = switch (tone) {
      PastelTone.mint => (uc.mintBg, uc.mintFg),
      PastelTone.peach => (uc.peachBg, uc.peachFg),
      PastelTone.butter => (uc.butterBg, uc.butterFg),
      PastelTone.lavender => (uc.lavenderBg, uc.lavenderFg),
      PastelTone.sky => (uc.skyBg, uc.skyFg),
      PastelTone.neutral => (uc.cardAlt, uc.textMuted),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

PastelTone toneForSafety(SafetyLevel s) => switch (s) {
  SafetyLevel.safe => PastelTone.mint,
  SafetyLevel.checkFirst => PastelTone.butter,
  SafetyLevel.protectedKeep => PastelTone.lavender,
  SafetyLevel.systemManaged => PastelTone.neutral,
};

PastelTone toneForCategory(CleanupCategory c) => switch (c) {
  CleanupCategory.ios || CleanupCategory.design => PastelTone.lavender,
  CleanupCategory.web ||
  CleanupCategory.backend ||
  CleanupCategory.everydayBusiness => PastelTone.sky,
  CleanupCategory.gaming => PastelTone.butter,
  CleanupCategory.android || CleanupCategory.aiIde => PastelTone.mint,
  CleanupCategory.system => PastelTone.peach,
};

class DiskUsageBar extends StatelessWidget {
  const DiskUsageBar({
    super.key,
    required this.diskSpace,
    required this.reclaimableBytes,
  });

  final DiskSpaceInfo diskSpace;
  final int reclaimableBytes;

  @override
  Widget build(BuildContext context) {
    final uc = context.uc;
    final total = diskSpace.totalBytes <= 0 ? 1 : diskSpace.totalBytes;
    final reclaim = reclaimableBytes.clamp(0, diskSpace.usedBytes);
    final keptUsed = (diskSpace.usedBytes - reclaim).clamp(0, total);
    final free = diskSpace.availableBytes.clamp(0, total);

    final keptFlex = (keptUsed / total * 1000).round().clamp(1, 1000);
    final recFlex = (reclaim / total * 1000).round();
    final freeFlex = (free / total * 1000).round().clamp(1, 1000);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: SizedBox(
            height: 8,
            child: Row(
              children: [
                Expanded(
                  flex: keptFlex,
                  child: Container(color: uc.textMuted.withValues(alpha: 0.45)),
                ),
                if (recFlex > 0)
                  Expanded(
                    flex: recFlex,
                    child: Container(color: uc.mintFg),
                  ),
                Expanded(
                  flex: freeFlex,
                  child: Container(color: uc.cardAlt),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Used / Reclaimable / Free',
          style: TextStyle(fontSize: 11, color: uc.textMuted),
        ),
      ],
    );
  }
}

class CommandBlock extends StatelessWidget {
  const CommandBlock({super.key, required this.command, this.compact = false});

  final String command;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final uc = context.uc;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 8 : 10,
      ),
      decoration: BoxDecoration(
        color: uc.codeBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: uc.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: SelectableText(
              command,
              style: TextStyle(
                fontFamily: 'SF Mono',
                fontFamilyFallback: const ['Menlo', 'monospace'],
                fontSize: 12,
                height: 1.45,
                color: uc.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: 'Copy command',
            child: InkWell(
              mouseCursor: SystemMouseCursors.click,
              hoverColor: uc.textPrimary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(6),
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: command));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Command copied to clipboard'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              },
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(Icons.copy_rounded, size: 15, color: uc.textMuted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CleanupRow extends StatefulWidget {
  const CleanupRow({
    super.key,
    required this.item,
    required this.selected,
    required this.onToggle,
    required this.onReveal,
    required this.onQueueCommand,
    this.showCategoryPill = false,
  });

  final CleanupItem item;
  final bool selected;
  final VoidCallback onToggle;
  final VoidCallback onReveal;
  final VoidCallback onQueueCommand;
  final bool showCategoryPill;

  @override
  State<CleanupRow> createState() => _CleanupRowState();
}

class _CleanupRowState extends State<CleanupRow> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final uc = context.uc;
    final item = widget.item;
    final cmd = CommandBuilder.commandForItem(item);

    return Container(
      decoration: BoxDecoration(
        color: uc.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: widget.selected
              ? uc.lavenderFg.withValues(alpha: 0.45)
              : uc.border,
        ),
      ),
      child: Column(
        children: [
          InkWell(
            mouseCursor: SystemMouseCursors.click,
            hoverColor: uc.textPrimary.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(14),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Row(
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: item.isSelectable
                        ? Checkbox(
                            value: widget.selected,
                            onChanged: (_) => widget.onToggle(),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                          )
                        : Icon(
                            Icons.lock_outline_rounded,
                            size: 16,
                            color: uc.textMuted,
                          ),
                  ),
                  const SizedBox(width: 14),
                  if (widget.showCategoryPill) ...[
                    PastelBadge(
                      label: item.category.shortLabel,
                      tone: toneForCategory(item.category),
                    ),
                    const SizedBox(width: 14),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: item.isSelectable
                                ? uc.textPrimary
                                : uc.textMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12.5, color: uc.textMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  if (item.isDuplicate) ...[
                    const PastelBadge(
                      label: 'Duplicate Found',
                      tone: PastelTone.peach,
                    ),
                    const SizedBox(width: 8),
                  ],
                  PastelBadge(
                    label: item.needsAdmin
                        ? 'Admin'
                        : (item.needsFullDiskAccess
                              ? 'FDA'
                              : item.safety.label),
                    tone: item.needsAdmin
                        ? PastelTone.peach
                        : toneForSafety(item.safety),
                  ),
                  const SizedBox(width: 16),
                  SizedBox(
                    width: 82,
                    child: Text(
                      item.sizeBytes > 0 ? formatBytes(item.sizeBytes) : '-',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: uc.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton(
                    tooltip: 'Copy Terminal command',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.copy_rounded,
                      size: 16,
                      color: uc.textMuted,
                    ),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: cmd));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Copied command for ${item.title}'),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                  ),
                  const SizedBox(width: 2),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 160),
                    child: Icon(
                      Icons.expand_more_rounded,
                      size: 18,
                      color: uc.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_expanded)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(56, 2, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Divider(height: 1, color: uc.border),
                  const SizedBox(height: 14),
                  Text(
                    item.reason,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: uc.textMuted,
                    ),
                  ),
                  if (item.lastUsedAt != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Last modified: ${item.lastUsedAt!.toLocal().toString().split('.').first}',
                      style: TextStyle(fontSize: 12, color: uc.textMuted),
                    ),
                  ],
                  const SizedBox(height: 12),
                  for (final path in item.paths)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: SelectableText(
                        path,
                        style: TextStyle(
                          fontFamily: 'SF Mono',
                          fontFamilyFallback: const ['Menlo', 'monospace'],
                          fontSize: 11.5,
                          color: uc.textMuted,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  CommandBlock(command: cmd, compact: true),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    children: [
                      OutlinedButton.icon(
                        onPressed: widget.onReveal,
                        icon: const Icon(Icons.folder_open_rounded, size: 15),
                        label: const Text('Reveal in Finder'),
                      ),
                      OutlinedButton.icon(
                        onPressed: widget.onQueueCommand,
                        icon: const Icon(Icons.terminal_rounded, size: 15),
                        label: const Text('Add to Command Queue'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
