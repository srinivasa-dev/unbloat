import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/app_constants.dart';
import '../../core/models/cleanup_item.dart';
import '../../theme/unbloat_theme.dart';
import '../widgets/formatted_legal_text.dart';
import '../widgets/unbloat_widgets.dart';
import 'unbloat_dialog_helper.dart';

class DisclaimerGateDialog extends StatefulWidget {
  const DisclaimerGateDialog({
    super.key,
    required this.discoveredRoots,
    required this.onAccept,
    required this.onOpenUrl,
  });

  final List<String> discoveredRoots;
  final void Function(List<String> selectedRoots) onAccept;
  final void Function(String url) onOpenUrl;

  @override
  State<DisclaimerGateDialog> createState() => _DisclaimerGateDialogState();
}

class _DisclaimerGateDialogState extends State<DisclaimerGateDialog> {
  late final Set<String> _roots = {...widget.discoveredRoots};
  bool _accepted = false;

  @override
  Widget build(BuildContext context) {
    final uc = context.uc;
    return Dialog(
      backgroundColor: uc.dialogBg,
      surfaceTintColor: Colors.transparent,
      elevation: 24,
      shadowColor: uc.dialogShadow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: uc.dialogBorder, width: 1.2),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Image.asset(
                    'assets/icon/unbloat_icon.png',
                    width: 48,
                    height: 48,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome to ${AppConstants.appName}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '100% Offline · Open Source (Apache 2.0) · by ${AppConstants.author}',
                          style: TextStyle(fontSize: 12.5, color: uc.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: uc.peachBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: uc.peachFg.withValues(alpha: 0.25)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Important Disclaimer (Read Before Using)',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: uc.peachFg,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      AppConstants.shortDisclaimer,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.55,
                        color: uc.peachFg,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Defaults to Move to Trash where supported. Official CLI tools (simctl, brew, pnpm, docker) and Permanent Delete bypass Trash. Always keep backups.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.5,
                        color: uc.peachFg.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.discoveredRoots.isNotEmpty) ...[
                const SizedBox(height: 22),
                Text(
                  'Optional project folders for active-version protection:',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: widget.discoveredRoots.map((root) {
                    final selected = _roots.contains(root);
                    return MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: FilterChip(
                        selected: selected,
                        label: Text(root),
                        onSelected: (v) => setState(() {
                          if (v) {
                            _roots.add(root);
                          } else {
                            _roots.remove(root);
                          }
                        }),
                      ),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 20),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _accepted,
                onChanged: (v) => setState(() => _accepted = v ?? false),
                title: const Text(
                  'I understand and accept the Disclaimer, Terms & Conditions, and Privacy Policy.',
                  style: TextStyle(fontSize: 13.5, height: 1.4),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  TextButton(
                    onPressed: () => LegalDocDialog.show(
                      context,
                      title: 'Disclaimer',
                      assetPath: 'assets/legal/disclaimer.md',
                      onlineUrl: AppConstants.disclaimerUrl,
                      onOpenUrl: widget.onOpenUrl,
                    ),
                    child: const Text('Read Disclaimer'),
                  ),
                  TextButton(
                    onPressed: () => LegalDocDialog.show(
                      context,
                      title: 'Terms & Conditions',
                      assetPath: 'assets/legal/terms.md',
                      onlineUrl: AppConstants.termsUrl,
                      onOpenUrl: widget.onOpenUrl,
                    ),
                    child: const Text('Read Terms'),
                  ),
                  TextButton(
                    onPressed: () => LegalDocDialog.show(
                      context,
                      title: 'Privacy Policy',
                      assetPath: 'assets/legal/privacy.md',
                      onlineUrl: AppConstants.privacyUrl,
                      onOpenUrl: widget.onOpenUrl,
                    ),
                    child: const Text('Read Privacy Policy'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  FilledButton(
                    onPressed: _accepted
                        ? () => widget.onAccept(_roots.toList())
                        : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: uc.primaryBtnBg,
                      foregroundColor: uc.primaryBtnFg,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('I Understand & Continue'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ConfirmCleanDialog extends StatelessWidget {
  const ConfirmCleanDialog({
    super.key,
    required this.items,
    required this.mode,
  });

  final List<CleanupItem> items;
  final DeletionMode mode;

  static Future<bool> show(
    BuildContext context, {
    required List<CleanupItem> items,
    required DeletionMode mode,
  }) async {
    final result = await showUnbloatDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ConfirmCleanDialog(items: items, mode: mode),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final uc = context.uc;
    final totalBytes = items.fold<int>(0, (sum, i) => sum + i.sizeBytes);
    final hasCli = items.any((i) => i.usesCli);
    final hasAdmin = items.any((i) => i.needsAdmin);

    return AlertDialog(
      backgroundColor: uc.dialogBg,
      surfaceTintColor: Colors.transparent,
      elevation: 24,
      shadowColor: uc.dialogShadow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: uc.dialogBorder, width: 1.2),
      ),
      titlePadding: const EdgeInsets.fromLTRB(28, 24, 28, 12),
      contentPadding: const EdgeInsets.fromLTRB(28, 4, 28, 20),
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      title: Text(
        'Confirm cleanup (${items.length} items · ${formatBytes(totalBytes)})',
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580, maxHeight: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                PastelBadge(
                  label: mode == DeletionMode.trash
                      ? 'Default: Move to Trash'
                      : 'Permanent Delete',
                  tone: mode == DeletionMode.trash
                      ? PastelTone.mint
                      : PastelTone.peach,
                ),
                if (hasCli)
                  const PastelBadge(
                    label: 'Official CLI bypasses Trash',
                    tone: PastelTone.butter,
                  ),
                if (hasAdmin)
                  const PastelBadge(
                    label: 'Admin prompt required',
                    tone: PastelTone.peach,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var idx = 0; idx < items.length; idx++) ...[
                      if (idx > 0) Divider(height: 1, color: uc.border),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    items[idx].title,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    items[idx].displayPath,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: uc.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              formatBytes(items[idx].sizeBytes),
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: uc.peachBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'You are responsible for reviewing these items. The developer is not liable for any lost files.',
                style: TextStyle(fontSize: 11.5, color: uc.peachFg),
              ),
            ),
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: uc.primaryBtnBg,
            foregroundColor: uc.primaryBtnFg,
          ),
          child: Text(
            mode == DeletionMode.trash
                ? 'Confirm & Clean'
                : 'Permanently Delete',
          ),
        ),
      ],
    );
  }
}

class LegalDocDialog extends StatelessWidget {
  const LegalDocDialog({
    super.key,
    required this.title,
    required this.assetPath,
    required this.onlineUrl,
    required this.onOpenUrl,
  });

  final String title;
  final String assetPath;
  final String onlineUrl;
  final void Function(String url) onOpenUrl;

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String assetPath,
    required String onlineUrl,
    required void Function(String url) onOpenUrl,
  }) => showUnbloatDialog(
    context: context,
    builder: (_) => LegalDocDialog(
      title: title,
      assetPath: assetPath,
      onlineUrl: onlineUrl,
      onOpenUrl: onOpenUrl,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final uc = context.uc;
    final isPlainLicense = assetPath.endsWith('.txt');
    return AlertDialog(
      backgroundColor: uc.dialogBg,
      surfaceTintColor: Colors.transparent,
      elevation: 24,
      shadowColor: uc.dialogShadow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: uc.dialogBorder, width: 1.2),
      ),
      titlePadding: const EdgeInsets.fromLTRB(28, 24, 28, 12),
      contentPadding: const EdgeInsets.fromLTRB(28, 8, 28, 20),
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      title: Row(
        children: [
          Expanded(child: Text(title)),
          const PastelBadge(label: 'Offline Copy', tone: PastelTone.mint),
        ],
      ),
      content: SizedBox(
        width: 680,
        height: 480,
        child: FutureBuilder<String>(
          future: rootBundle.loadString(assetPath),
          builder: (_, snap) {
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return SingleChildScrollView(
              padding: const EdgeInsets.only(right: 12),
              child: FormattedLegalText(
                content: snap.data!,
                isPlainLicense: isPlainLicense,
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => onOpenUrl(onlineUrl),
          child: const Text('Open Online'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

class AboutUnbloatDialog extends StatelessWidget {
  const AboutUnbloatDialog({
    super.key,
    required this.onOpenUrl,
    this.onCheckUpdates,
  });

  final void Function(String url) onOpenUrl;
  final VoidCallback? onCheckUpdates;

  @override
  Widget build(BuildContext context) {
    final uc = context.uc;
    return AlertDialog(
      backgroundColor: uc.dialogBg,
      surfaceTintColor: Colors.transparent,
      elevation: 24,
      shadowColor: uc.dialogShadow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: uc.dialogBorder, width: 1.2),
      ),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/icon/unbloat_icon.png', width: 64, height: 64),
            const SizedBox(height: 10),
            Text(
              AppConstants.appName,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(
              'Version ${AppConstants.version} (${AppConstants.buildNumber})',
              style: TextStyle(fontSize: 12, color: uc.textMuted),
            ),
            const SizedBox(height: 10),
            Text(
              '100% offline macOS storage auditor and cleaner for everyday users, gamers, designers, and developers.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: uc.textPrimary),
            ),
            const SizedBox(height: 12),
            Text(
              'Created by ${AppConstants.author}',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              AppConstants.copyright,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: uc.textMuted),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                if (onCheckUpdates != null)
                  FilledButton.tonal(
                    onPressed: onCheckUpdates,
                    child: const Text('Check for Updates'),
                  ),
                OutlinedButton(
                  onPressed: () => onOpenUrl(AppConstants.websiteUrl),
                  child: const Text('Website'),
                ),
                OutlinedButton(
                  onPressed: () => onOpenUrl(AppConstants.repoUrl),
                  child: const Text('GitHub'),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
