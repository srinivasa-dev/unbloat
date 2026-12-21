import 'package:material_ui/material_ui.dart';

import '../../core/app_constants.dart';
import '../../core/app_controller.dart';
import '../../core/services/update_service.dart';
import '../../theme/unbloat_theme.dart';
import '../widgets/unbloat_widgets.dart';
import 'unbloat_dialog_helper.dart';

class UpdateDialog extends StatefulWidget {
  const UpdateDialog({super.key, required this.controller});

  final AppController controller;

  static Future<void> show(BuildContext context, AppController controller) =>
      showUnbloatDialog<void>(
        context: context,
        barrierDismissible: true,
        builder: (_) => UpdateDialog(controller: controller),
      );

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  bool _checking = true;
  bool _installing = false;
  UpdateCheckResult? _checkResult;
  UpdateProgress? _progress;
  String? _installError;
  String? _manualDmgPath;

  @override
  void initState() {
    super.initState();
    _runCheck();
  }

  Future<void> _runCheck() async {
    setState(() {
      _checking = true;
      _installError = null;
      _manualDmgPath = null;
    });
    final res = await widget.controller.checkForUpdates();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _checkResult = res;
    });
  }

  Future<void> _startInstall(UpdateInfo info) async {
    setState(() {
      _installing = true;
      _installError = null;
      _progress = const UpdateProgress(
        stage: 'verifying',
        fraction: 0.04,
        message: 'Preparing update...',
      );
    });
    final res = await widget.controller.installUpdate(
      info,
      onProgress: (p) {
        if (!mounted) return;
        setState(() => _progress = p);
      },
    );
    if (!mounted) return;
    setState(() {
      _installing = false;
      if (!res.ok) {
        _installError = res.error ?? 'Update failed.';
      } else if (!res.autoRelaunch && res.manualDmgPath != null) {
        _manualDmgPath = res.manualDmgPath;
      }
    });
  }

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
        constraints: const BoxConstraints(maxWidth: 580),
        child: Padding(
          padding: const EdgeInsets.all(26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: uc.skyBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.system_update_alt_rounded,
                      color: uc.skyFg,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Software Update',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Current version: v${AppConstants.version} · Manual check only',
                          style: TextStyle(fontSize: 12, color: uc.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _buildBody(context),
              const SizedBox(height: 20),
              _buildActions(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final uc = context.uc;

    if (_checking) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
            Text(
              'Checking GitHub Releases for a newer version...',
              style: TextStyle(fontSize: 13.5, color: uc.textMuted),
            ),
          ],
        ),
      );
    }

    final result = _checkResult;
    if (result == null || !result.ok) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: uc.peachBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: uc.peachFg.withValues(alpha: 0.25)),
        ),
        child: Text(
          result?.error ?? 'Could not check for updates right now.',
          style: TextStyle(fontSize: 13, color: uc.peachFg),
        ),
      );
    }

    final update = result.update;
    if (update == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: uc.mintBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: uc.mintFg.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Icon(Icons.check_circle_outline_rounded, color: uc.mintFg),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'You are up to date (Unbloat v${AppConstants.version}).',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: uc.mintFg,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            PastelBadge(
              label: 'v${AppConstants.version} -> ${update.tagName}',
              tone: PastelTone.mint,
            ),
            const PastelBadge(label: 'SHA-256 Verified', tone: PastelTone.sky),
          ],
        ),
        if (update.releaseNotes.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxHeight: 160),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: uc.card,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: uc.border),
            ),
            child: SingleChildScrollView(
              child: Text(
                update.releaseNotes,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.5,
                  color: uc.textPrimary,
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Text(
          'Unsigned open-source note: after installing an update, macOS may ask you to toggle Full Disk Access back on once.',
          style: TextStyle(fontSize: 11.5, color: uc.textMuted),
        ),
        if (_installing && _progress != null) ...[
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _progress!.fraction <= 0 ? null : _progress!.fraction,
              backgroundColor: uc.cardAlt,
              color: uc.mintFg,
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _progress!.message,
            style: TextStyle(fontSize: 12, color: uc.textMuted),
          ),
        ],
        if (_installError != null) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: uc.peachBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              _installError!,
              style: TextStyle(fontSize: 12.5, color: uc.peachFg),
            ),
          ),
        ],
        if (_manualDmgPath != null) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: uc.skyBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'Verified DMG opened in Finder ($_manualDmgPath). Drag Unbloat into /Applications to finish updating.',
              style: TextStyle(fontSize: 12.5, color: uc.skyFg),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildActions(BuildContext context) {
    final uc = context.uc;
    final update = _checkResult?.update;

    return Wrap(
      alignment: WrapAlignment.end,
      spacing: 8,
      runSpacing: 8,
      children: [
        if (!_checking && update == null)
          OutlinedButton(
            onPressed: _runCheck,
            child: const Text('Check Again'),
          ),
        if (update != null && !_installing)
          TextButton(
            onPressed: () =>
                widget.controller.nativeBridge.openUrl(update.releasePageUrl),
            child: const Text('Open Release Page'),
          ),
        if (update != null)
          FilledButton(
            onPressed: _installing ? null : () => _startInstall(update),
            style: FilledButton.styleFrom(
              backgroundColor: uc.primaryBtnBg,
              foregroundColor: uc.primaryBtnFg,
            ),
            child: Text(_installing ? 'Updating...' : 'Download & Install'),
          ),
        TextButton(
          onPressed: _installing ? null : () => Navigator.of(context).pop(),
          child: Text(update != null ? 'Later' : 'Close'),
        ),
      ],
    );
  }
}
