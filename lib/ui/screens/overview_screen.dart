import 'package:material_ui/material_ui.dart';

import '../../core/app_controller.dart';
import '../../core/models/cleanup_item.dart';
import '../../theme/unbloat_theme.dart';
import '../dialogs/full_disk_access_dialog.dart';
import '../widgets/unbloat_widgets.dart';

class OverviewScreen extends StatelessWidget {
  const OverviewScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final uc = context.uc;
    final topItems = controller.items.take(12).toList();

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
                    'Disk Overview',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    controller.isScanning
                        ? controller.scanStatusText
                        : (controller.lastScannedAt == null
                              ? 'Ready to inspect your Mac offline'
                              : 'Last scanned: ${controller.lastScannedAt!.toLocal().toString().split('.').first} · ${controller.items.length} items found'),
                    style: TextStyle(fontSize: 13, color: uc.textMuted),
                  ),
                ],
              ),
            ),
            if (!controller.hasFullDiskAccess) ...[
              OutlinedButton.icon(
                onPressed: () => FullDiskAccessDialog.show(context, controller),
                icon: const Icon(Icons.shield_outlined, size: 15),
                label: const Text('Full Disk Access'),
              ),
              const SizedBox(width: 8),
            ],
            FilledButton.icon(
              onPressed: controller.isScanning ? null : controller.runScan,
              style: FilledButton.styleFrom(
                backgroundColor: uc.primaryBtnBg,
                foregroundColor: uc.primaryBtnFg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: controller.isScanning
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: uc.primaryBtnFg,
                      ),
                    )
                  : const Icon(Icons.refresh_rounded, size: 16),
              label: Text(controller.isScanning ? 'Scanning...' : 'Rescan'),
            ),
          ],
        ),
        if (controller.isScanning) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: controller.scanProgress == 0
                  ? null
                  : controller.scanProgress,
              backgroundColor: uc.cardAlt,
              color: uc.mintFg,
              minHeight: 5,
            ),
          ),
        ],
        const SizedBox(height: 28),
        Row(
          children: [
            Expanded(
              child: _KpiCard(
                label: 'Reclaimable',
                value: formatBytes(controller.totalReclaimableBytes),
                subtitle:
                    '${controller.items.where((i) => i.isSelectable).length} selectable items',
                bg: uc.mintBg,
                labelColor: uc.mintFg,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: _KpiCard(
                label: 'Duplicate Runtimes',
                value: formatBytes(controller.duplicateBytes),
                subtitle: controller.duplicateCount == 0
                    ? 'No duplicate simulator images'
                    : '${controller.duplicateCount} duplicate image(s) detected',
                bg: uc.peachBg,
                labelColor: uc.peachFg,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Container(
                constraints: const BoxConstraints(minHeight: 138),
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: uc.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: uc.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Free Disk Space',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: uc.textMuted,
                      ),
                    ),
                    Text(
                      formatBytes(controller.diskSpace.availableBytes),
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: uc.textPrimary,
                      ),
                    ),
                    DiskUsageBar(
                      diskSpace: controller.diskSpace,
                      reclaimableBytes: controller.totalReclaimableBytes,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 32),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Top Opportunities',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (controller.items.isNotEmpty)
              Text(
                'Click any row to inspect paths, reason, and copyable command',
                style: TextStyle(fontSize: 12, color: uc.textMuted),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (controller.items.isEmpty && !controller.isScanning)
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: uc.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: uc.border),
            ),
            child: Center(
              child: Text(
                'No large cache items detected yet. Click Rescan to check your Mac.',
                style: TextStyle(color: uc.textMuted),
              ),
            ),
          )
        else
          for (final item in topItems) ...[
            CleanupRow(
              item: item,
              selected: controller.selectedIds.contains(item.id),
              showCategoryPill: true,
              onToggle: () => controller.toggleSelection(item.id),
              onReveal: () =>
                  controller.nativeBridge.revealInFinder(item.paths.first),
              onQueueCommand: () => controller.addToCommandQueue(
                item,
                'Added manually from Overview',
              ),
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.bg,
    required this.labelColor,
  });

  final String label;
  final String value;
  final String subtitle;
  final Color bg;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    final uc = context.uc;
    return Container(
      constraints: const BoxConstraints(minHeight: 138),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: labelColor.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: labelColor,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: uc.textPrimary,
            ),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, color: uc.textMuted),
          ),
        ],
      ),
    );
  }
}
