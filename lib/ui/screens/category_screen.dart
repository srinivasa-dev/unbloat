import 'package:material_ui/material_ui.dart';

import '../../core/app_controller.dart';
import '../../core/models/cleanup_item.dart';
import '../../theme/unbloat_theme.dart';
import '../widgets/unbloat_widgets.dart';

enum _CategoryFilter { all, safe, duplicates, checkFirst, admin }

class CategoryScreen extends StatefulWidget {
  const CategoryScreen({
    super.key,
    required this.category,
    required this.controller,
  });

  final CleanupCategory category;
  final AppController controller;

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  _CategoryFilter _filter = _CategoryFilter.all;

  @override
  void didUpdateWidget(covariant CategoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.category != widget.category) {
      _filter = _CategoryFilter.all;
    }
  }

  @override
  Widget build(BuildContext context) {
    final uc = context.uc;
    final all = widget.controller.itemsForCategory(widget.category);
    final filtered = all
        .where(
          (i) => switch (_filter) {
            _CategoryFilter.all => true,
            _CategoryFilter.safe => i.safety == SafetyLevel.safe,
            _CategoryFilter.duplicates => i.isDuplicate,
            _CategoryFilter.checkFirst => i.safety == SafetyLevel.checkFirst,
            _CategoryFilter.admin => i.needsAdmin || i.needsFullDiskAccess,
          },
        )
        .toList();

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
                    widget.category.label,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.category.description,
                    style: TextStyle(fontSize: 13, color: uc.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton(
              onPressed: () =>
                  widget.controller.selectSafeInCategory(widget.category),
              child: const Text('Select Safe'),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _chip('All (${all.length})', _CategoryFilter.all),
            _chip(
              'Safe (${all.where((i) => i.safety == SafetyLevel.safe).length})',
              _CategoryFilter.safe,
            ),
            if (all.any((i) => i.isDuplicate))
              _chip(
                'Duplicates (${all.where((i) => i.isDuplicate).length})',
                _CategoryFilter.duplicates,
              ),
            _chip(
              'Check First (${all.where((i) => i.safety == SafetyLevel.checkFirst).length})',
              _CategoryFilter.checkFirst,
            ),
            _chip(
              'Admin / FDA (${all.where((i) => i.needsAdmin || i.needsFullDiskAccess).length})',
              _CategoryFilter.admin,
            ),
          ],
        ),
        const SizedBox(height: 22),
        if (filtered.isEmpty)
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: uc.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: uc.border),
            ),
            child: Center(
              child: Text(
                'Nothing found matching this filter.',
                style: TextStyle(color: uc.textMuted),
              ),
            ),
          )
        else
          for (final item in filtered) ...[
            CleanupRow(
              item: item,
              selected: widget.controller.selectedIds.contains(item.id),
              onToggle: () => widget.controller.toggleSelection(item.id),
              onReveal: () => widget.controller.nativeBridge.revealInFinder(
                item.paths.first,
              ),
              onQueueCommand: () => widget.controller.addToCommandQueue(
                item,
                'Added from ${widget.category.label}',
              ),
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }

  Widget _chip(String label, _CategoryFilter value) {
    final selected = _filter == value;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _filter = value),
      ),
    );
  }
}
