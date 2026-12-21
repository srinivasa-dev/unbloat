import 'package:material_ui/material_ui.dart';

import '../core/app_constants.dart';
import '../core/app_controller.dart';
import '../core/models/cleanup_item.dart';
import '../theme/unbloat_theme.dart';
import 'dialogs/legal_and_confirm_dialogs.dart';
import 'dialogs/unbloat_dialog_helper.dart';
import 'dialogs/update_dialog.dart';
import 'dialogs/walkthrough_dialog.dart';
import 'screens/category_screen.dart';
import 'screens/command_queue_screen.dart';
import 'screens/history_screen.dart';
import 'screens/overview_screen.dart';
import 'screens/settings_screen.dart';
import 'widgets/unbloat_widgets.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<AppShell> createState() => _AppShellState();
}

/// Shared SnackBar helper for cleanup actions across AppShell and CommandQueue.
void showCleanupResultSnackBar(
  BuildContext context, {
  required AppController controller,
  required CleanupBatchResult result,
  required DeletionMode mode,
}) {
  final String message;
  if (result.succeededCount == 0 && result.queuedCount > 0) {
    message =
        'Could not clean ${result.queuedCount} item(s) automatically. Moved to Command Queue.';
  } else if (mode == DeletionMode.trash) {
    message =
        'Moved ${result.succeededCount} item(s) (~${formatBytes(result.estimatedBytesFreed)}) to Trash. Empty Trash to free disk space.'
        '${result.queuedCount > 0 ? ' ${result.queuedCount} moved to Command Queue.' : ''}';
  } else {
    message =
        'Deleted ${result.succeededCount} item(s) (~${formatBytes(result.estimatedBytesFreed)}).'
        '${result.queuedCount > 0 ? ' ${result.queuedCount} moved to Command Queue.' : ''}';
  }

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 5),
        action: result.queuedCount > 0
            ? SnackBarAction(
                label: 'View Queue',
                onPressed: () => controller.setNav(NavDestination.commandQueue),
              )
            : null,
      ),
    );
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  bool _disclaimerShown = false;
  bool _walkthroughShown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.controller.isInitialized) {
      widget.controller.refreshFullDiskAccess();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final uc = context.uc;

    if (c.isInitialized && c.settings.needsDisclaimer && !_disclaimerShown) {
      _disclaimerShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showUnbloatDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => DisclaimerGateDialog(
            discoveredRoots: c.discoveredProjectRoots,
            onOpenUrl: c.nativeBridge.openUrl,
            onAccept: (roots) async {
              Navigator.of(ctx).pop();
              await c.acceptDisclaimerAndRoots(roots);
              if (!mounted) return;
              _walkthroughShown = true;
              await WalkthroughDialog.show(this.context, c);
            },
          ),
        );
      });
    } else if (c.isInitialized &&
        c.settings.needsWalkthrough &&
        !_walkthroughShown &&
        !_disclaimerShown) {
      _walkthroughShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        WalkthroughDialog.show(context, c);
      });
    }

    return Scaffold(
      body: Row(
        children: [
          // Unified Sidebar (no theme toggle at bottom — lives in Settings!)
          Container(
            width: 256,
            decoration: BoxDecoration(
              color: uc.sidebar,
              border: Border(right: BorderSide(color: uc.border)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                  child: Row(
                    children: [
                      Image.asset(
                        'assets/icon/unbloat_icon.png',
                        width: 38,
                        height: 38,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppConstants.appName,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: uc.textPrimary,
                              ),
                            ),
                            const PastelBadge(
                              label: '100% Offline',
                              tone: PastelTone.mint,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    children: [
                      _navItem(
                        NavDestination.overview,
                        'Overview',
                        Icons.grid_view_rounded,
                      ),
                      _sectionLabel(context, 'CATEGORIES'),
                      _navItem(
                        NavDestination.everyday,
                        'Everyday & Business',
                        Icons.work_outline_rounded,
                        cat: CleanupCategory.everydayBusiness,
                      ),
                      _navItem(
                        NavDestination.gaming,
                        'Gaming',
                        Icons.sports_esports_outlined,
                        cat: CleanupCategory.gaming,
                      ),
                      _navItem(
                        NavDestination.design,
                        'UI/UX & Design',
                        Icons.brush_outlined,
                        cat: CleanupCategory.design,
                      ),
                      _navItem(
                        NavDestination.ios,
                        'Mobile & iOS',
                        Icons.phone_iphone_rounded,
                        cat: CleanupCategory.ios,
                      ),
                      _navItem(
                        NavDestination.android,
                        'Android & Flutter',
                        Icons.android_rounded,
                        cat: CleanupCategory.android,
                      ),
                      _navItem(
                        NavDestination.web,
                        'Web & Node',
                        Icons.language_rounded,
                        cat: CleanupCategory.web,
                      ),
                      _navItem(
                        NavDestination.backend,
                        'Backend & Docker',
                        Icons.storage_rounded,
                        cat: CleanupCategory.backend,
                      ),
                      _navItem(
                        NavDestination.aiIde,
                        'AI Tools & IDEs',
                        Icons.memory_rounded,
                        cat: CleanupCategory.aiIde,
                      ),
                      _navItem(
                        NavDestination.system,
                        'System Bloat',
                        Icons.cleaning_services_outlined,
                        cat: CleanupCategory.system,
                      ),
                      _sectionLabel(context, 'TOOLS'),
                      _navItem(
                        NavDestination.commandQueue,
                        'Command Queue',
                        Icons.terminal_rounded,
                      ),
                      _navItem(
                        NavDestination.history,
                        'History',
                        Icons.history_rounded,
                      ),
                      _navItem(
                        NavDestination.settings,
                        'Settings',
                        Icons.settings_outlined,
                      ),
                    ],
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: uc.border)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Apache-2.0 · v${AppConstants.version}',
                          style: TextStyle(fontSize: 11.5, color: uc.textMuted),
                        ),
                      ),
                      if (c.availableUpdate != null)
                        InkWell(
                          mouseCursor: SystemMouseCursors.click,
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => UpdateDialog.show(context, c),
                          child: PastelBadge(
                            label: c.availableUpdate!.tagName,
                            tone: PastelTone.mint,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Main Content + Bottom Sticky Action Bar
          Expanded(
            child: Column(
              children: [
                Expanded(child: _buildBody(c)),
                if (c.activeNav != NavDestination.settings &&
                    c.activeNav != NavDestination.history)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 36,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: uc.card,
                      border: Border(top: BorderSide(color: uc.border)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 12,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                '${c.selectedIds.length} items selected · ${formatBytes(c.selectedBytes)}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: uc.textPrimary,
                                ),
                              ),
                              Tooltip(
                                message:
                                    'Deletion mode: ${c.settings.deletionMode.label}. Click to change in Settings.',
                                child: InkWell(
                                  mouseCursor: SystemMouseCursors.click,
                                  hoverColor: uc.textPrimary.withValues(
                                    alpha: 0.05,
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                  onTap: () =>
                                      c.setNav(NavDestination.settings),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 3,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'Mode: ${c.settings.deletionMode.label}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color:
                                                c.settings.deletionMode ==
                                                    DeletionMode.trash
                                                ? uc.textMuted
                                                : uc.peachFg,
                                          ),
                                        ),
                                        const SizedBox(width: 5),
                                        Icon(
                                          Icons.info_outline_rounded,
                                          size: 14,
                                          color:
                                              c.settings.deletionMode ==
                                                  DeletionMode.trash
                                              ? uc.textMuted
                                              : uc.peachFg,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        OutlinedButton(
                          onPressed: () =>
                              c.setNav(NavDestination.commandQueue),
                          child: const Text('Preview Commands'),
                        ),
                        const SizedBox(width: 10),
                        FilledButton(
                          onPressed: c.selectedItems.isEmpty || c.isCleaning
                              ? null
                              : () async {
                                  final targets = c.selectedItems;
                                  final mode = c.settings.deletionMode;
                                  final ok = await ConfirmCleanDialog.show(
                                    context,
                                    items: targets,
                                    mode: mode,
                                  );
                                  if (!ok) return;
                                  final res = await c.cleanItems(targets);
                                  if (!context.mounted) return;
                                  showCleanupResultSnackBar(
                                    context,
                                    controller: c,
                                    result: res,
                                    mode: mode,
                                  );
                                },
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
                          child: Text(
                            c.isCleaning ? 'Cleaning...' : 'Clean Selected',
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 20, 12, 8),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: context.uc.textMuted,
        ),
      ),
    );
  }

  Widget _navItem(
    NavDestination dest,
    String label,
    IconData icon, {
    CleanupCategory? cat,
  }) {
    final uc = context.uc;
    final active = widget.controller.activeNav == dest;
    final bytes = cat != null ? widget.controller.bytesForCategory(cat) : 0;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: InkWell(
        mouseCursor: SystemMouseCursors.click,
        hoverColor: uc.textPrimary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(10),
        onTap: () => widget.controller.setNav(dest),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: active ? uc.lavenderBg : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 17,
                color: active ? uc.lavenderFg : uc.textMuted,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                    color: active ? uc.lavenderFg : uc.textPrimary,
                  ),
                ),
              ),
              if (bytes >= 1024 * 1024 * 100)
                Text(
                  formatBytes(bytes),
                  style: TextStyle(fontSize: 10.5, color: uc.textMuted),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(AppController c) => switch (c.activeNav) {
    NavDestination.overview => OverviewScreen(controller: c),
    NavDestination.everyday => CategoryScreen(
      category: CleanupCategory.everydayBusiness,
      controller: c,
    ),
    NavDestination.gaming => CategoryScreen(
      category: CleanupCategory.gaming,
      controller: c,
    ),
    NavDestination.design => CategoryScreen(
      category: CleanupCategory.design,
      controller: c,
    ),
    NavDestination.ios => CategoryScreen(
      category: CleanupCategory.ios,
      controller: c,
    ),
    NavDestination.android => CategoryScreen(
      category: CleanupCategory.android,
      controller: c,
    ),
    NavDestination.web => CategoryScreen(
      category: CleanupCategory.web,
      controller: c,
    ),
    NavDestination.backend => CategoryScreen(
      category: CleanupCategory.backend,
      controller: c,
    ),
    NavDestination.aiIde => CategoryScreen(
      category: CleanupCategory.aiIde,
      controller: c,
    ),
    NavDestination.system => CategoryScreen(
      category: CleanupCategory.system,
      controller: c,
    ),
    NavDestination.commandQueue => CommandQueueScreen(controller: c),
    NavDestination.history => HistoryScreen(controller: c),
    NavDestination.settings => SettingsScreen(controller: c),
  };
}
