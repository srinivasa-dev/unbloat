import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unbloat/core/app_controller.dart';
import 'package:unbloat/core/models/cleanup_item.dart';
import 'package:unbloat/core/services/disk_service.dart';
import 'package:unbloat/core/services/settings_store.dart';
import 'package:unbloat/main.dart';
import 'package:unbloat/theme/unbloat_theme.dart';
import 'package:unbloat/ui/dialogs/legal_and_confirm_dialogs.dart';
import 'package:unbloat/ui/widgets/formatted_legal_text.dart';

class _TestNativeBridge extends NativeBridgeClient {
  @override
  Future<bool> checkFullDiskAccess() async => false;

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
  final List<HistoryEntry> _history = [];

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
        ),
      );

      final controller = AppController(
        nativeBridge: _TestNativeBridge(),
        settingsStore: store,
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
}
