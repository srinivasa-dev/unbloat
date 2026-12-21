import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_constants.dart';
import '../../core/app_controller.dart';
import '../../core/models/cleanup_item.dart';
import '../../theme/unbloat_theme.dart';
import '../dialogs/full_disk_access_dialog.dart';
import '../dialogs/legal_and_confirm_dialogs.dart';
import '../dialogs/unbloat_dialog_helper.dart';
import '../dialogs/update_dialog.dart';
import '../dialogs/walkthrough_dialog.dart';
import '../widgets/unbloat_widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final uc = context.uc;
    final s = controller.settings;

    return ListView(
      padding: const EdgeInsets.fromLTRB(40, 32, 40, 44),
      children: [
        Text('Settings', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 28),

        // Appearance (moved into Settings, System default, 2 Dark variants!)
        _SectionCard(
          title: 'Appearance',
          child: Column(
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: [
                  const Text(
                    'Theme Mode',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SegmentedButton<ThemePreference>(
                    segments: const [
                      ButtonSegment(
                        value: ThemePreference.system,
                        label: Text('System'),
                      ),
                      ButtonSegment(
                        value: ThemePreference.light,
                        label: Text('Light'),
                      ),
                      ButtonSegment(
                        value: ThemePreference.dark,
                        label: Text('Dark'),
                      ),
                    ],
                    selected: {s.themePreference},
                    onSelectionChanged: (sel) =>
                        controller.updateThemePreference(sel.first),
                  ),
                ],
              ),
              Divider(height: 36, color: uc.border),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Dark Style',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        'Applies when using Dark mode or macOS Dark appearance',
                        style: TextStyle(fontSize: 11.5, color: uc.textMuted),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _SwatchCard(
                        label: 'Slate',
                        swatch: const Color(0xFF141518),
                        innerSwatch: const Color(0xFF1C1E22),
                        selected: s.darkVariant == DarkVariant.slate,
                        onTap: () =>
                            controller.updateDarkVariant(DarkVariant.slate),
                      ),
                      const SizedBox(width: 10),
                      _SwatchCard(
                        label: 'Pure Black',
                        swatch: const Color(0xFF000000),
                        innerSwatch: const Color(0xFF0E0F11),
                        selected: s.darkVariant == DarkVariant.pureBlack,
                        onTap: () =>
                            controller.updateDarkVariant(DarkVariant.pureBlack),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // Deletion Safety
        _SectionCard(
          title: 'Deletion Safety',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: [
                  const Text(
                    'Default Mode',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SegmentedButton<DeletionMode>(
                    segments: const [
                      ButtonSegment(
                        value: DeletionMode.trash,
                        label: Text('Move to Trash'),
                      ),
                      ButtonSegment(
                        value: DeletionMode.permanent,
                        label: Text('Permanent Delete'),
                      ),
                    ],
                    selected: {s.deletionMode},
                    onSelectionChanged: (sel) async {
                      final next = sel.first;
                      await controller.updateDeletionMode(next);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                next == DeletionMode.trash
                                    ? 'Default mode set to Move to Trash.'
                                    : 'Default mode set to Permanent Delete. Files bypass Trash.',
                              ),
                              duration: const Duration(seconds: 3),
                            ),
                          );
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Move to Trash is the safe default. Empty Trash in Finder to reclaim APFS disk space. Official CLIs (simctl, brew, pnpm, docker) delete directly and cannot use Trash.',
                style: TextStyle(fontSize: 12, color: uc.textMuted),
              ),
              Divider(height: 32, color: uc.border),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Full Disk Access',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 8),
                      PastelBadge(
                        label: controller.hasFullDiskAccess
                            ? 'Granted'
                            : 'Not Granted',
                        tone: controller.hasFullDiskAccess
                            ? PastelTone.mint
                            : PastelTone.butter,
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      TextButton.icon(
                        onPressed: controller.refreshFullDiskAccess,
                        icon: const Icon(Icons.refresh_rounded, size: 15),
                        label: const Text('Re-check'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () =>
                            FullDiskAccessDialog.show(context, controller),
                        icon: const Icon(Icons.shield_outlined, size: 15),
                        label: const Text('Set Up Full Disk Access'),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // Project Folders
        _SectionCard(
          title: 'Project Folders (Active-Version Protection)',
          trailing: OutlinedButton.icon(
            onPressed: () async {
              final path = await getDirectoryPath();
              if (path != null && path.isNotEmpty) {
                await controller.addProjectRoot(path);
              }
            },
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('Add Folder'),
          ),
          child: s.projectRoots.isEmpty
              ? Text(
                  'No project folders added. Add folders like ~/StudioProjects or ~/Projects to protect active Gradle, NDK, and Node versions and find stale artifacts.',
                  style: TextStyle(fontSize: 12.5, color: uc.textMuted),
                )
              : Column(
                  children: [
                    for (final root in s.projectRoots)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Icon(
                              Icons.folder_outlined,
                              size: 16,
                              color: uc.textMuted,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                root,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Remove folder',
                              icon: Icon(
                                Icons.close_rounded,
                                size: 16,
                                color: uc.textMuted,
                              ),
                              onPressed: () =>
                                  controller.removeProjectRoot(root),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 22),

        // Guided Walkthrough
        _SectionCard(
          title: 'Guided Walkthrough',
          trailing: OutlinedButton.icon(
            onPressed: () =>
                WalkthroughDialog.show(context, controller, isReplay: true),
            icon: const Icon(Icons.replay_rounded, size: 16),
            label: const Text('Replay Walkthrough'),
          ),
          child: Text(
            'Review the sample scan preview, Move to Trash defaults, Full Disk Access setup, and Command Queue fallback anytime. Does not touch any files on your Mac.',
            style: TextStyle(fontSize: 12.5, color: uc.textMuted),
          ),
        ),
        const SizedBox(height: 22),

        // Updates (manual-only)
        _SectionCard(
          title: 'Updates',
          trailing: OutlinedButton.icon(
            onPressed: () => UpdateDialog.show(context, controller),
            icon: const Icon(Icons.system_update_alt_rounded, size: 16),
            label: const Text('Check for Updates'),
          ),
          child: Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Installed: v${AppConstants.version}. Checks GitHub Releases only when you click Check for Updates (zero background requests).',
                style: TextStyle(fontSize: 12.5, color: uc.textMuted),
              ),
              if (controller.availableUpdate != null)
                PastelBadge(
                  label: '${controller.availableUpdate!.tagName} available',
                  tone: PastelTone.mint,
                ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // Disclaimer, Privacy & Legal
        _SectionCard(
          title: 'Disclaimer, Privacy & Open Source',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: uc.peachBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Offline scanning by default. Manual update checks only. ${AppConstants.shortDisclaimer}',
                  style: TextStyle(fontSize: 12.5, color: uc.peachFg),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: () => LegalDocDialog.show(
                      context,
                      title: 'Disclaimer',
                      assetPath: 'assets/legal/disclaimer.md',
                      onlineUrl: AppConstants.disclaimerUrl,
                      onOpenUrl: controller.nativeBridge.openUrl,
                    ),
                    child: const Text('View Disclaimer'),
                  ),
                  OutlinedButton(
                    onPressed: () => LegalDocDialog.show(
                      context,
                      title: 'Privacy Policy',
                      assetPath: 'assets/legal/privacy.md',
                      onlineUrl: AppConstants.privacyUrl,
                      onOpenUrl: controller.nativeBridge.openUrl,
                    ),
                    child: const Text('Privacy Policy'),
                  ),
                  OutlinedButton(
                    onPressed: () => LegalDocDialog.show(
                      context,
                      title: 'Terms & Conditions',
                      assetPath: 'assets/legal/terms.md',
                      onlineUrl: AppConstants.termsUrl,
                      onOpenUrl: controller.nativeBridge.openUrl,
                    ),
                    child: const Text('Terms & Conditions'),
                  ),
                  OutlinedButton(
                    onPressed: () => LegalDocDialog.show(
                      context,
                      title: 'Apache License 2.0',
                      assetPath: 'assets/legal/apache_2_0.txt',
                      onlineUrl: '${AppConstants.repoUrl}/blob/main/LICENSE',
                      onOpenUrl: controller.nativeBridge.openUrl,
                    ),
                    child: const Text('Apache-2.0 License'),
                  ),
                  OutlinedButton(
                    onPressed: () => showUnbloatDialog(
                      context: context,
                      builder: (_) => AboutUnbloatDialog(
                        onOpenUrl: controller.nativeBridge.openUrl,
                        onCheckUpdates: () {
                          Navigator.of(context).pop();
                          UpdateDialog.show(context, controller);
                        },
                      ),
                    ),
                    child: const Text('About Unbloat'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child, this.trailing});

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final uc = context.uc;
    return Container(
      padding: const EdgeInsets.all(24),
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
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}

class _SwatchCard extends StatelessWidget {
  const _SwatchCard({
    required this.label,
    required this.swatch,
    required this.innerSwatch,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color swatch;
  final Color innerSwatch;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final uc = context.uc;
    return InkWell(
      mouseCursor: SystemMouseCursors.click,
      hoverColor: uc.textPrimary.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        width: 112,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: uc.cardAlt,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? uc.lavenderFg : uc.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Container(
              height: 36,
              decoration: BoxDecoration(
                color: swatch,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: uc.border),
              ),
              child: Align(
                alignment: Alignment.centerRight,
                child: Container(
                  width: 44,
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: innerSwatch,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: uc.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
