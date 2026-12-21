import 'package:material_ui/material_ui.dart';

import '../../core/app_controller.dart';
import '../../theme/unbloat_theme.dart';
import '../widgets/unbloat_widgets.dart';
import 'full_disk_access_dialog.dart';
import 'unbloat_dialog_helper.dart';

class _SampleRowData {
  const _SampleRowData({
    required this.id,
    required this.category,
    required this.categoryTone,
    required this.title,
    required this.path,
    required this.size,
    required this.badge,
    required this.badgeTone,
    required this.reason,
    required this.command,
  });

  final String id;
  final String category;
  final PastelTone categoryTone;
  final String title;
  final String path;
  final String size;
  final String badge;
  final PastelTone badgeTone;
  final String reason;
  final String command;
}

const _sampleRows = [
  _SampleRowData(
    id: 'xcode',
    category: 'iOS',
    categoryTone: PastelTone.lavender,
    title: 'Xcode DerivedData',
    path: '~/Library/Developer/Xcode/DerivedData',
    size: '8.4 GB',
    badge: 'Safe',
    badgeTone: PastelTone.mint,
    reason:
        'Build intermediates. Xcode regenerates these when you build again.',
    command: 'rm -rf ~/Library/Developer/Xcode/DerivedData/*',
  ),
  _SampleRowData(
    id: 'gradle',
    category: 'Android',
    categoryTone: PastelTone.mint,
    title: 'Gradle Cache & Old Wrappers',
    path: '~/.gradle/caches',
    size: '5.2 GB',
    badge: 'Safe',
    badgeTone: PastelTone.mint,
    reason: 'Active wrapper versions used by your project folders stay locked.',
    command: 'rm -rf ~/.gradle/caches/*',
  ),
  _SampleRowData(
    id: 'steam',
    category: 'Gaming',
    categoryTone: PastelTone.butter,
    title: 'Steam Shader Cache',
    path: '~/Library/Application Support/Steam/steamapps/shadercache',
    size: '2.1 GB',
    badge: 'Check First',
    badgeTone: PastelTone.butter,
    reason: 'Precompiled shaders only. Game saves and ROMs are never touched.',
    command:
        'rm -rf ~/Library/Application\\ Support/Steam/steamapps/shadercache/*',
  ),
  _SampleRowData(
    id: 'ai',
    category: 'AI & IDE',
    categoryTone: PastelTone.sky,
    title: 'AI Tool & CLI Caches',
    path: '~/.cache/huggingface',
    size: '1.8 GB',
    badge: 'Safe',
    badgeTone: PastelTone.mint,
    reason: 'Cached downloads that can be fetched again when needed.',
    command: 'du -sh ~/.cache/huggingface',
  ),
];

class WalkthroughDialog extends StatefulWidget {
  const WalkthroughDialog({
    super.key,
    required this.controller,
    this.isReplay = false,
  });

  final AppController controller;
  final bool isReplay;

  static Future<void> show(
    BuildContext context,
    AppController controller, {
    bool isReplay = false,
  }) => showUnbloatDialog<void>(
    context: context,
    barrierDismissible: isReplay,
    builder: (_) =>
        WalkthroughDialog(controller: controller, isReplay: isReplay),
  );

  @override
  State<WalkthroughDialog> createState() => _WalkthroughDialogState();
}

class _WalkthroughDialogState extends State<WalkthroughDialog> {
  static const int _totalSteps = 4;

  int _step = 0;
  final Set<String> _sampleSelected = {'xcode', 'gradle', 'ai'};
  String? _expandedSampleId = 'xcode';

  Future<void> _finish() async {
    Navigator.of(context).pop();
    await widget.controller.completeWalkthrough(scanIfNeeded: !widget.isReplay);
  }

  @override
  Widget build(BuildContext context) {
    final uc = context.uc;
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        return Dialog(
          backgroundColor: uc.dialogBg,
          surfaceTintColor: Colors.transparent,
          elevation: 24,
          shadowColor: uc.dialogShadow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: uc.dialogBorder, width: 1.2),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720, maxHeight: 680),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(32, 26, 32, 16),
                  child: Row(
                    children: [
                      Image.asset(
                        'assets/icon/unbloat_icon.png',
                        width: 40,
                        height: 40,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _titleForStep(_step),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Step ${_step + 1} of $_totalSteps · Sample preview (nothing on your Mac is changed)',
                              style: TextStyle(
                                fontSize: 12,
                                color: uc.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(onPressed: _finish, child: const Text('Skip')),
                    ],
                  ),
                ),
                Divider(height: 1, color: uc.border),

                // Content
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(32, 22, 32, 22),
                    child: _buildStepBody(context),
                  ),
                ),

                Divider(height: 1, color: uc.border),

                // Footer navigation
                Padding(
                  padding: const EdgeInsets.fromLTRB(32, 16, 32, 20),
                  child: Row(
                    children: [
                      Row(
                        children: [
                          for (var i = 0; i < _totalSteps; i++) ...[
                            Container(
                              width: i == _step ? 22 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: i == _step ? uc.lavenderFg : uc.border,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            if (i < _totalSteps - 1) const SizedBox(width: 6),
                          ],
                        ],
                      ),
                      const Spacer(),
                      if (_step > 0) ...[
                        OutlinedButton(
                          onPressed: () => setState(() => _step--),
                          child: const Text('Back'),
                        ),
                        const SizedBox(width: 10),
                      ],
                      FilledButton(
                        onPressed: _step == _totalSteps - 1
                            ? _finish
                            : () => setState(() => _step++),
                        style: FilledButton.styleFrom(
                          backgroundColor: uc.primaryBtnBg,
                          foregroundColor: uc.primaryBtnFg,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                        ),
                        child: Text(
                          _step == _totalSteps - 1
                              ? (widget.isReplay ? 'Done' : 'Start Real Scan')
                              : 'Next',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _titleForStep(int step) => switch (step) {
    0 => 'Try a Sample Scan',
    1 => 'How Safety & Trash Work',
    2 => 'Optional Full Disk Access',
    _ => 'Command Queue & Offline Control',
  };

  Widget _buildStepBody(BuildContext context) => switch (_step) {
    0 => _buildSampleScanStep(context),
    1 => _buildSafetyStep(context),
    2 => _buildFdaStep(context),
    _ => _buildCommandQueueStep(context),
  };

  Widget _buildSampleScanStep(BuildContext context) {
    final uc = context.uc;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Unbloat finds hidden caches macOS groups under "System Data". Try checking items or clicking a sample row below to inspect its reason and copyable command.',
          style: TextStyle(fontSize: 13.5, height: 1.5, color: uc.textMuted),
        ),
        const SizedBox(height: 16),
        for (final row in _sampleRows) ...[
          _buildSampleRowCard(context, row),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildSampleRowCard(BuildContext context, _SampleRowData row) {
    final uc = context.uc;
    final selected = _sampleSelected.contains(row.id);
    final expanded = _expandedSampleId == row.id;

    return Container(
      decoration: BoxDecoration(
        color: uc.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? uc.lavenderFg.withValues(alpha: 0.5) : uc.border,
        ),
      ),
      child: Column(
        children: [
          InkWell(
            mouseCursor: SystemMouseCursors.click,
            borderRadius: BorderRadius.circular(12),
            onTap: () =>
                setState(() => _expandedSampleId = expanded ? null : row.id),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      value: selected,
                      onChanged: (_) => setState(() {
                        if (selected) {
                          _sampleSelected.remove(row.id);
                        } else {
                          _sampleSelected.add(row.id);
                        }
                      }),
                    ),
                  ),
                  const SizedBox(width: 10),
                  PastelBadge(label: row.category, tone: row.categoryTone),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          row.title,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          row.path,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11.5, color: uc.textMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  PastelBadge(label: row.badge, tone: row.badgeTone),
                  const SizedBox(width: 12),
                  Text(
                    row.size,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 18,
                    color: uc.textMuted,
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(48, 0, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.reason,
                    style: TextStyle(fontSize: 12.5, color: uc.textMuted),
                  ),
                  const SizedBox(height: 8),
                  CommandBlock(command: row.command, compact: true),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSafetyStep(BuildContext context) {
    final uc = context.uc;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Every cleanup always opens a confirmation dialog first. Here is how each deletion tier behaves:',
          style: TextStyle(fontSize: 13.5, height: 1.5, color: uc.textMuted),
        ),
        const SizedBox(height: 16),
        _InfoCard(
          bg: uc.mintBg,
          fg: uc.mintFg,
          icon: Icons.delete_outline_rounded,
          title: 'Move to Trash (Default)',
          body: 'Standard folders move to macOS Trash so you can restore them anytime. Remember to empty Trash to actually free disk space on APFS.',
        ),
        const SizedBox(height: 12),
        _InfoCard(
          bg: uc.butterBg,
          fg: uc.butterFg,
          icon: Icons.terminal_rounded,
          title: 'Official CLIs (Direct Delete)',
          body: 'Tools like xcrun simctl, brew, pnpm, and docker clean through their own CLIs. They bypass Trash and are always labeled before you confirm.',
        ),
        const SizedBox(height: 12),
        _InfoCard(
          bg: uc.lavenderBg,
          fg: uc.lavenderFg,
          icon: Icons.lock_outline_rounded,
          title: 'Active-Project Protection',
          body: 'Add folders like ~/StudioProjects or ~/Projects in Settings so Unbloat locks Gradle, NDK, and Node versions currently in use.',
        ),
      ],
    );
  }

  Widget _buildFdaStep(BuildContext context) {
    final uc = context.uc;
    final granted = widget.controller.hasFullDiskAccess;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Most developer caches scan immediately with no extra permissions. Grant Full Disk Access only if you want Unbloat to inspect Mail, Safari, or MobileSync backups.',
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: uc.textMuted,
                ),
              ),
            ),
            const SizedBox(width: 12),
            PastelBadge(
              label: granted ? 'Granted' : 'Not Granted',
              tone: granted ? PastelTone.mint : PastelTone.butter,
            ),
          ],
        ),
        const SizedBox(height: 16),
        _InfoCard(
          bg: uc.skyBg,
          fg: uc.skyFg,
          icon: Icons.info_outline_rounded,
          title: 'Why Unbloat is not listed by default',
          body: 'macOS hides non-App Store apps from Full Disk Access until you add them manually with the + button (or drag Unbloat.app into the list).',
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () =>
              FullDiskAccessDialog.show(context, widget.controller),
          icon: const Icon(Icons.shield_outlined, size: 16),
          label: const Text('Open Full Disk Access Setup Guide'),
        ),
      ],
    );
  }

  Widget _buildCommandQueueStep(BuildContext context) {
    final uc = context.uc;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Whenever macOS blocks direct cleanup (for admin caches, missing Full Disk Access, or SIP-protected locations), Unbloat puts the exact command in Command Queue so you can review and run it in Terminal.',
          style: TextStyle(fontSize: 13.5, height: 1.5, color: uc.textMuted),
        ),
        const SizedBox(height: 16),
        const CommandBlock(command: 'xcrun simctl runtime delete <UUID>'),
        const SizedBox(height: 16),
        _InfoCard(
          bg: uc.mintBg,
          fg: uc.mintFg,
          icon: Icons.wifi_off_rounded,
          title: 'Offline-First Guarantee',
          body: 'Scanning and cleaning make zero network requests. Updates check GitHub only when you click Check for Updates in Settings. Confirm anytime with: lsof -i -a -c Unbloat',
        ),
        const SizedBox(height: 12),
        _InfoCard(
          bg: uc.cardAlt,
          fg: uc.textPrimary,
          icon: Icons.replay_rounded,
          title: 'Replay Anytime',
          body: 'You can reopen this walkthrough anytime from Settings under Guided Walkthrough -> Replay Walkthrough.',
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.bg,
    required this.fg,
    required this.icon,
    required this.title,
    required this.body,
  });

  final Color bg;
  final Color fg;
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final uc = context.uc;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: uc.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: fg),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: uc.textPrimary.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
