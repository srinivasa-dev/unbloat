import 'package:material_ui/material_ui.dart';

import '../../core/app_controller.dart';
import '../../core/models/cleanup_item.dart';
import '../../theme/unbloat_theme.dart';
import '../widgets/unbloat_widgets.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final uc = context.uc;
    final entries = controller.history;
    final total = entries
        .where((e) => e.status == 'ok')
        .fold<int>(0, (sum, e) => sum + e.estimatedBytes);

    return ListView(
      padding: const EdgeInsets.fromLTRB(40, 32, 40, 40),
      children: [
        Text(
          'Cleanup History',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 4),
        Text(
          'Stored locally in ~/Library/Application Support/Unbloat/history.jsonl · Total processed: ${formatBytes(total)}',
          style: TextStyle(fontSize: 13, color: uc.textMuted),
        ),
        const SizedBox(height: 24),
        if (entries.isEmpty)
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: uc.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: uc.border),
            ),
            child: Center(
              child: Text(
                'No cleanup actions recorded yet.',
                style: TextStyle(color: uc.textMuted),
              ),
            ),
          )
        else
          for (final entry in entries) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: uc.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: uc.border),
              ),
              child: Row(
                children: [
                  PastelBadge(
                    label: entry.status == 'ok' ? 'Done' : 'Queued',
                    tone: entry.status == 'ok'
                        ? PastelTone.mint
                        : PastelTone.butter,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.title,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${entry.timestamp.toLocal().toString().split('.').first} · mode: ${entry.mode}${entry.error != null ? ' · ${entry.error}' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11.5, color: uc.textMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    formatBytes(entry.estimatedBytes),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}
