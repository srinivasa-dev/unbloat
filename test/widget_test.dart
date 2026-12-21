import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unbloat/core/app_controller.dart';
import 'package:unbloat/core/models/cleanup_item.dart';
import 'package:unbloat/core/services/disk_service.dart';
import 'package:unbloat/core/services/settings_store.dart';
import 'package:unbloat/core/services/update_service.dart';
import 'package:unbloat/main.dart';
import 'package:unbloat/scanners/scanner.dart';
import 'package:unbloat/theme/unbloat_theme.dart';
import 'package:unbloat/ui/app_shell.dart';
import 'package:unbloat/ui/dialogs/full_disk_access_dialog.dart';
import 'package:unbloat/ui/dialogs/legal_and_confirm_dialogs.dart';
import 'package:unbloat/ui/dialogs/update_dialog.dart';
import 'package:unbloat/ui/dialogs/walkthrough_dialog.dart';
import 'package:unbloat/ui/widgets/formatted_legal_text.dart';

class _FakeUpdateService extends UpdateService {
  _FakeUpdateService({required this.result});

  UpdateCheckResult result;

  @override
  Future<UpdateCheckResult> checkForUpdate({
    String currentVersion = '0.2.0',
  }) async => result;
}

class _TestNativeBridge extends NativeBridgeClient {
  bool fdaGranted = false;
  int fdaCheckCalls = 0;
  int openFdaCalls = 0;
  int revealAppCalls = 0;
  String bundlePath = '/Applications/Unbloat.app';

  @override
  Future<bool> checkFullDiskAccess() async {
    fdaCheckCalls++;
    return fdaGranted;
  }

  @override
  Future<bool> openFullDiskAccessSettings() async {
    openFdaCalls++;
    return true;
  }

  @override
  Future<String> getAppBundlePath() async => bundlePath;

  @override
  Future<bool> revealAppInFinder() async {
    revealAppCalls++;
    return true;
  }

  @override
  Future<DiskSpaceInfo> getDiskSpace([
    String path = '/System/Volumes/Data',
  ]) async => const DiskSpaceInfo(
    totalBytes: 500000000000,
    usedBytes: 200000000000,
    availableBytes: 300000000000,
  );
}

class _InMemorySettingsStore extends SettingsStore {
  _InMemorySettingsStore([this._settings = const AppSettings()]);

  AppSettings _settings;
  final _history = <HistoryEntry>[];

  @override
  Future<AppSettings> load() async => _settings;

  @override
  Future<void> save(AppSettings settings) async {
    _settings = settings;
  }

  @override
  Future<List<HistoryEntry>> loadHistory() async => List.unmodifiable(_history);

  @override
  Future<void> appendHistory(HistoryEntry entry) async {
    _history.insert(0, entry);
  }
}

void main() {
  testWidgets(
    'shows mandatory first-launch disclaimer gate and disables continue until checked',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = AppController(
        nativeBridge: _TestNativeBridge(),
        settingsStore: _InMemorySettingsStore(),
      );
      await controller.initialize(autoScan: false);

      await tester.pumpWidget(UnbloatApp(controller: controller));
      await tester.pumpAndSettle();

      expect(find.text('Welcome to Unbloat'), findsOneWidget);
      expect(
        find.text('Important Disclaimer (Read Before Using)'),
        findsOneWidget,
      );

      final btn = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'I Understand & Continue'),
      );
      expect(btn.onPressed, isNull);

      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();

      final enabledBtn = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'I Understand & Continue'),
      );
      expect(enabledBtn.onPressed, isNotNull);
    },
  );

  testWidgets(
    'Settings switches ThemeMode and Dark Variant (Slate vs Pure Black)',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final store = _InMemorySettingsStore(
        const AppSettings(
          acceptedDisclaimerVersion: 1,
          onboardingCompleted: true,
          walkthroughCompleted: true,
        ),
      );

      final controller = AppController(
        nativeBridge: _TestNativeBridge(),
        settingsStore: store,
        scannerRunner: ScannerRunner(scanners: const []),
      );
      await controller.initialize(autoScan: false);
      controller.setNav(NavDestination.settings);

      await tester.pumpWidget(UnbloatApp(controller: controller));
      await tester.pumpAndSettle();

      expect(controller.settings.themePreference, ThemePreference.system);
      expect(controller.settings.deletionMode, DeletionMode.trash);

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(controller.settings.themePreference, ThemePreference.dark);

      await tester.tap(find.text('Pure Black'));
      await tester.pumpAndSettle();
      expect(controller.settings.darkVariant, DarkVariant.pureBlack);

      final matApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(
        matApp.darkTheme?.scaffoldBackgroundColor,
        UnbloatColors.pureBlack.canvas,
      );
    },
  );

  testWidgets(
    'ConfirmCleanDialog shows Move to Trash default and disclaimer notice',
    (tester) async {
      const item = CleanupItem(
        id: 'x',
        category: CleanupCategory.web,
        title: 'npm Cache',
        subtitle: 'sub',
        paths: ['/tmp/npm'],
        sizeBytes: 5000000,
        safety: SafetyLevel.safe,
        privilege: PrivilegeLevel.user,
        reason: 'test',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildUnbloatTheme(UnbloatColors.light, Brightness.light),
          home: const Scaffold(
            body: ConfirmCleanDialog(items: [item], mode: DeletionMode.trash),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Default: Move to Trash'), findsOneWidget);
      expect(
        find.textContaining('not liable for any lost files'),
        findsOneWidget,
      );
      expect(find.text('Confirm & Clean'), findsOneWidget);
    },
  );

  testWidgets(
    'FormattedLegalText renders headings and bullets without raw markdown syntax',
    (tester) async {
      const rawMd = '''
# Privacy Policy

Last updated: December 20, 2026

## Verification

Run `lsof -i -a -c Unbloat` while **Unbloat** is open.

- Zero telemetry
- Zero network requests
''';

      await tester.pumpWidget(
        MaterialApp(
          theme: buildUnbloatTheme(UnbloatColors.light, Brightness.light),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: FormattedLegalText(content: rawMd),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Verification'), findsOneWidget);
      expect(find.textContaining('# Privacy'), findsNothing);
      expect(find.textContaining('## Verification'), findsNothing);
      expect(find.textContaining('**Unbloat**'), findsNothing);
      expect(find.textContaining('`lsof'), findsNothing);
    },
  );

  testWidgets(
    'shows interactive sample walkthrough after disclaimer and saves completion',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final store = _InMemorySettingsStore(
        const AppSettings(
          acceptedDisclaimerVersion: 1,
          onboardingCompleted: true,
          walkthroughCompleted: false,
        ),
      );
      final controller = AppController(
        nativeBridge: _TestNativeBridge(),
        settingsStore: store,
        scannerRunner: ScannerRunner(scanners: const []),
      );
      await controller.initialize(autoScan: false);

      await tester.pumpWidget(UnbloatApp(controller: controller));
      await tester.pumpAndSettle();

      expect(find.text('Try a Sample Scan'), findsOneWidget);
      expect(find.text('Xcode DerivedData'), findsOneWidget);
      expect(find.text('Steam Shader Cache'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('How Safety & Trash Work'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Optional Full Disk Access'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Command Queue & Offline Control'), findsOneWidget);

      await tester.tap(find.text('Start Real Scan'));
      await tester.pumpAndSettle();
      expect(controller.settings.walkthroughCompleted, isTrue);
      expect(find.byType(WalkthroughDialog), findsNothing);
    },
  );

  testWidgets(
    'Settings can replay walkthrough and open guided Full Disk Access dialog',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final bridge = _TestNativeBridge();
      final store = _InMemorySettingsStore(
        const AppSettings(
          acceptedDisclaimerVersion: 1,
          onboardingCompleted: true,
          walkthroughCompleted: true,
        ),
      );
      final controller = AppController(
        nativeBridge: bridge,
        settingsStore: store,
      );
      await controller.initialize(autoScan: false);
      controller.setNav(NavDestination.settings);

      await tester.pumpWidget(UnbloatApp(controller: controller));
      await tester.pumpAndSettle();

      // Open guided FDA dialog.
      await tester.tap(find.text('Set Up Full Disk Access'));
      await tester.pumpAndSettle();
      expect(find.byType(FullDiskAccessDialog), findsOneWidget);
      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(find.text('/Applications/Unbloat.app'), findsOneWidget);

      await tester.tap(find.text('Open Full Disk Access'));
      await tester.pumpAndSettle();
      expect(bridge.openFdaCalls, 1);

      await tester.tap(find.text('Reveal in Finder'));
      await tester.pumpAndSettle();
      expect(bridge.revealAppCalls, 1);

      // App resume should re-check FDA automatically.
      final callsBeforeResume = bridge.fdaCheckCalls;
      bridge.fdaGranted = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(bridge.fdaCheckCalls, greaterThan(callsBeforeResume));
      expect(controller.hasFullDiskAccess, isTrue);
      expect(find.text('Granted'), findsWidgets);

      await tester.ensureVisible(find.text('Close'));
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      // Replay walkthrough from Settings.
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -500));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Replay Walkthrough'));
      await tester.pumpAndSettle();
      expect(find.byType(WalkthroughDialog), findsOneWidget);
      expect(find.text('Try a Sample Scan'), findsOneWidget);
    },
  );

  testWidgets('theme and interactive widgets expose click mouse cursor', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = _InMemorySettingsStore(
      const AppSettings(
        acceptedDisclaimerVersion: 1,
        onboardingCompleted: true,
        walkthroughCompleted: true,
      ),
    );
    final controller = AppController(
      nativeBridge: _TestNativeBridge(),
      settingsStore: store,
    );
    await controller.initialize(autoScan: false);

    await tester.pumpWidget(UnbloatApp(controller: controller));
    await tester.pumpAndSettle();

    final theme = Theme.of(tester.element(find.byType(AppShell)));
    expect(
      theme.filledButtonTheme.style?.mouseCursor?.resolve({}),
      SystemMouseCursors.click,
    );
    expect(
      theme.outlinedButtonTheme.style?.mouseCursor?.resolve({}),
      SystemMouseCursors.click,
    );
    expect(
      theme.textButtonTheme.style?.mouseCursor?.resolve({}),
      SystemMouseCursors.click,
    );
    expect(
      theme.iconButtonTheme.style?.mouseCursor?.resolve({}),
      SystemMouseCursors.click,
    );
    expect(
      theme.segmentedButtonTheme.style?.mouseCursor?.resolve({}),
      SystemMouseCursors.click,
    );
    expect(
      theme.checkboxTheme.mouseCursor?.resolve({}),
      SystemMouseCursors.click,
    );
    expect(
      theme.listTileTheme.mouseCursor?.resolve({}),
      SystemMouseCursors.click,
    );
    expect(
      theme.filledButtonTheme.style?.mouseCursor?.resolve({
        WidgetState.disabled,
      }),
      SystemMouseCursors.basic,
    );

    final inkWells = tester.widgetList<InkWell>(find.byType(InkWell));
    expect(inkWells, isNotEmpty);
    for (final ink in inkWells) {
      final cursor = ink.mouseCursor;
      expect(
        cursor == SystemMouseCursors.click ||
            cursor.toString().contains('ButtonStyleButton_MouseCursor'),
        isTrue,
        reason: 'Unexpected cursor: $cursor',
      );
    }

    // Bottom bar deletion mode reads as a subtle info label and opens Settings on click.
    expect(find.text('Mode: Move to Trash'), findsOneWidget);
    await tester.tap(find.text('Mode: Move to Trash'));
    await tester.pumpAndSettle();
    expect(controller.activeNav, NavDestination.settings);
  });

  testWidgets(
    'Settings Move to Trash toggle and SnackBar text explain APFS Trash clearly',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final store = _InMemorySettingsStore(
        const AppSettings(
          acceptedDisclaimerVersion: 1,
          onboardingCompleted: true,
          walkthroughCompleted: true,
        ),
      );
      final controller = AppController(
        nativeBridge: _TestNativeBridge(),
        settingsStore: store,
        scannerRunner: ScannerRunner(scanners: const []),
      );
      await controller.initialize(autoScan: false);
      controller.setNav(NavDestination.settings);

      await tester.pumpWidget(UnbloatApp(controller: controller));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Permanent Delete'));
      await tester.pumpAndSettle();
      expect(controller.settings.deletionMode, DeletionMode.permanent);
      expect(find.textContaining('Files bypass Trash'), findsOneWidget);

      await tester.tap(find.text('Move to Trash'));
      await tester.pumpAndSettle();
      expect(controller.settings.deletionMode, DeletionMode.trash);
      expect(
        find.textContaining('Default mode set to Move to Trash'),
        findsOneWidget,
      );

      final scaffoldCtx = tester.element(find.byType(Scaffold).first);
      showCleanupResultSnackBar(
        scaffoldCtx,
        controller: controller,
        result: const CleanupBatchResult(
          succeededCount: 1,
          queuedCount: 0,
          estimatedBytesFreed: 1024 * 1024,
          actualBytesFreed: 0,
          queuedEntries: [],
          errors: [],
        ),
        mode: DeletionMode.trash,
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('to Trash. Empty Trash to free disk space.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Settings Check for Updates dialog displays update-available and up-to-date states',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeUpdater = _FakeUpdateService(
        result: const UpdateCheckResult(
          ok: true,
          latestVersion: '0.3.0',
          update: UpdateInfo(
            version: '0.3.0',
            tagName: 'v0.3.0',
            releaseNotes: 'Sample release notes',
            dmgUrl: 'https://github.com/srinivasa-dev/unbloat/raw/main/releases/v0.3.0/Unbloat-v0.3.0-macOS.dmg',
            sha256Url: 'https://github.com/srinivasa-dev/unbloat/raw/main/releases/v0.3.0/SHA256SUMS.txt',
            releasePageUrl:
                'https://github.com/srinivasa-dev/unbloat/releases/tag/v0.3.0',
          ),
        ),
      );
      final store = _InMemorySettingsStore(
        const AppSettings(
          acceptedDisclaimerVersion: 1,
          onboardingCompleted: true,
          walkthroughCompleted: true,
        ),
      );
      final controller = AppController(
        nativeBridge: _TestNativeBridge(),
        settingsStore: store,
        scannerRunner: ScannerRunner(scanners: const []),
        updateService: fakeUpdater,
      );
      await controller.initialize(autoScan: false);
      controller.setNav(NavDestination.settings);

      await tester.pumpWidget(UnbloatApp(controller: controller));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(Scrollable).last, const Offset(0, -650));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Check for Updates'));
      await tester.pumpAndSettle();

      expect(find.byType(UpdateDialog), findsOneWidget);
      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(find.text('SHA-256 Verified'), findsOneWidget);
      expect(find.text('Download & Install'), findsOneWidget);
      expect(find.text('Sample release notes'), findsOneWidget);

      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();
      expect(find.text('v0.3.0 available'), findsOneWidget);
      expect(find.text('v0.3.0'), findsOneWidget);

      // Switch to up-to-date and verify message.
      fakeUpdater.result = const UpdateCheckResult(
        ok: true,
        latestVersion: '0.2.0',
      );
      await tester.tap(find.text('Check for Updates'));
      await tester.pumpAndSettle();
      expect(find.textContaining('You are up to date'), findsOneWidget);
    },
  );
}
