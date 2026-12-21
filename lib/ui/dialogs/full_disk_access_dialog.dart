import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_controller.dart';
import '../../theme/unbloat_theme.dart';
import '../widgets/unbloat_widgets.dart';
import 'unbloat_dialog_helper.dart';

class FullDiskAccessDialog extends StatefulWidget {
  const FullDiskAccessDialog({super.key, required this.controller});

  final AppController controller;

  static Future<void> show(BuildContext context, AppController controller) =>
      showUnbloatDialog<void>(
        context: context,
        builder: (_) => FullDiskAccessDialog(controller: controller),
      );

  @override
  State<FullDiskAccessDialog> createState() => _FullDiskAccessDialogState();
}

class _FullDiskAccessDialogState extends State<FullDiskAccessDialog> {
  String _appPath = '/Applications/Unbloat.app';
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _loadAppPath();
  }

  Future<void> _loadAppPath() async {
    final path = await widget.controller.nativeBridge.getAppBundlePath();
    if (!mounted) return;
    setState(() => _appPath = path);
  }

  Future<void> _recheck() async {
    setState(() => _checking = true);
    await widget.controller.refreshFullDiskAccess();
    if (!mounted) return;
    setState(() => _checking = false);
  }

  @override
  Widget build(BuildContext context) {
    final uc = context.uc;
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final granted = widget.controller.hasFullDiskAccess;
        final outsideApps = !_appPath.startsWith('/Applications/');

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
            constraints: const BoxConstraints(maxWidth: 660),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: granted ? uc.mintBg : uc.butterBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          granted
                              ? Icons.verified_user_rounded
                              : Icons.shield_outlined,
                          color: granted ? uc.mintFg : uc.butterFg,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Full Disk Access (Optional)',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Needed only for Mail, Safari, and MobileSync backups',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: uc.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PastelBadge(
                        label: granted ? 'Granted' : 'Not Granted',
                        tone: granted ? PastelTone.mint : PastelTone.butter,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: uc.skyBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: uc.skyFg.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Text(
                      'Why is Unbloat not in the list yet? macOS never auto-adds non-App Store apps to Full Disk Access. You add Unbloat once with the + button or drag-and-drop.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: uc.skyFg,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _StepRow(
                    number: '1',
                    title: 'Open Full Disk Access in System Settings',
                    description: 'If macOS lands on Privacy & Security instead, click Full Disk Access in the list.',
                  ),
                  const SizedBox(height: 10),
                  _StepRow(
                    number: '2',
                    title: 'Click + (or drag Unbloat.app into the list)',
                    description: 'Use Reveal in Finder below to drag it straight in, or select the path shown below after clicking +.',
                  ),
                  const SizedBox(height: 10),
                  _StepRow(
                    number: '3',
                    title: 'Turn on the toggle for Unbloat',
                    description: 'Confirm with Touch ID or your password, then return here. Status refreshes automatically.',
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: uc.codeBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: uc.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Running app bundle',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: uc.textMuted,
                                ),
                              ),
                              const SizedBox(height: 3),
                              SelectableText(
                                _appPath,
                                style: TextStyle(
                                  fontFamily: 'SF Mono',
                                  fontFamilyFallback: const [
                                    'Menlo',
                                    'monospace',
                                  ],
                                  fontSize: 12,
                                  color: uc.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: _appPath),
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('App path copied to clipboard'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.copy_rounded, size: 14),
                          label: const Text('Copy Path'),
                        ),
                      ],
                    ),
                  ),
                  if (outsideApps) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Note: Unbloat is running outside /Applications. Move it to /Applications before granting Full Disk Access so the permission stays attached.',
                      style: TextStyle(fontSize: 12, color: uc.butterFg),
                    ),
                  ],
                  const SizedBox(height: 22),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        onPressed: () => widget.controller.nativeBridge
                            .openFullDiskAccessSettings(),
                        style: FilledButton.styleFrom(
                          backgroundColor: uc.primaryBtnBg,
                          foregroundColor: uc.primaryBtnFg,
                        ),
                        icon: const Icon(Icons.open_in_new_rounded, size: 16),
                        label: const Text('Open Full Disk Access'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () =>
                            widget.controller.nativeBridge.revealAppInFinder(),
                        icon: const Icon(Icons.folder_open_rounded, size: 16),
                        label: const Text('Reveal in Finder'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _checking ? null : _recheck,
                        icon: _checking
                            ? const SizedBox(
                                width: 13,
                                height: 13,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text('Re-check Status'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'You can skip this anytime and copy Terminal commands instead.',
                          style: TextStyle(fontSize: 11.5, color: uc.textMuted),
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.number,
    required this.title,
    required this.description,
  });

  final String number;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final uc = context.uc;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: uc.lavenderBg,
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: uc.lavenderFg,
            ),
          ),
        ),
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
                  color: uc.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.4,
                  color: uc.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
