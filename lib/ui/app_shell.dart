import 'package:material_ui/material_ui.dart';

import '../core/app_constants.dart';
import '../core/app_controller.dart';
import '../core/models/cleanup_item.dart';
import '../theme/unbloat_theme.dart';
import 'dialogs/legal_and_confirm_dialogs.dart';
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

class _AppShellState extends State<AppShell> {
  bool _disclaimerShown = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final uc = context.uc;

    if (c.isInitialized && c.settings.needsDisclaimer && !_disclaimerShown) {
      _disclaimerShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => DisclaimerGateDialog(
            discoveredRoots: c.discoveredProjectRoots,
            onOpenUrl: c.nativeBridge.openUrl,
            onAccept: (roots) async {
              Navigator.of(ctx).pop();
              await c.acceptDisclaimerAndRoots(roots);
            },
          ),
        );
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
                  child: Text(
                    'Apache-2.0 · v${AppConstants.version}',
                    style: TextStyle(fontSize: 11.5, color: uc.textMuted),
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
                        Text(
                          '${c.selectedIds.length} items selected · ${formatBytes(c.selectedBytes)}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: uc.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        PastelBadge(
                          label: c.settings.deletionMode.label,
                          tone: c.settings.deletionMode == DeletionMode.trash
                              ? PastelTone.mint
                              : PastelTone.peach,
                        ),
                        const Spacer(),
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
                                  final ok = await ConfirmCleanDialog.show(
                                    context,
                                    items: targets,
                                    mode: c.settings.deletionMode,
                                  );
                                  if (!ok) return;
                                  final res = await c.cleanItems(targets);
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Cleaned ${res.succeededCount} item(s) (~${formatBytes(res.estimatedBytesFreed)}).'
                                        '${res.queuedCount > 0 ? ' ${res.queuedCount} moved to Command Queue.' : ''}',
                                      ),
                                      duration: const Duration(seconds: 4),
                                    ),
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
