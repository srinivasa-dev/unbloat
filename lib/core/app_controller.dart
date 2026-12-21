import 'package:flutter/foundation.dart';

import '../scanners/ai_ide_scanner.dart';
import '../scanners/android_scanner.dart';
import '../scanners/backend_scanner.dart';
import '../scanners/design_scanner.dart';
import '../scanners/everyday_business_scanner.dart';
import '../scanners/gaming_scanner.dart';
import '../scanners/ios_scanner.dart';
import '../scanners/scanner.dart';
import '../scanners/system_scanner.dart';
import '../scanners/web_scanner.dart';
import 'app_constants.dart';
import 'models/cleanup_item.dart';
import 'services/cleanup_executor.dart';
import 'services/disk_service.dart';
import 'services/project_guard.dart';
import 'services/settings_store.dart';
import 'services/update_service.dart';

enum NavDestination {
  overview,
  everyday,
  gaming,
  design,
  ios,
  android,
  web,
  backend,
  aiIde,
  system,
  commandQueue,
  history,
  settings,
}

class AppController extends ChangeNotifier {
  AppController({
    DiskService? diskService,
    NativeBridgeClient? nativeBridge,
    SettingsStore? settingsStore,
    ProjectGuard? projectGuard,
    CleanupExecutor? cleanupExecutor,
    ScannerRunner? scannerRunner,
    UpdateService? updateService,
  }) : _disk = diskService ?? const DiskService(),
       nativeBridge = nativeBridge ?? NativeBridgeClient(),
       _settingsStore = settingsStore ?? SettingsStore(),
       _projectGuard = projectGuard ?? ProjectGuard(disk: diskService),
       updateService = updateService ?? UpdateService(),
       _scannerRunner =
           scannerRunner ??
           ScannerRunner(
             scanners: [
               EverydayBusinessScanner(),
               GamingScanner(),
               DesignScanner(),
               IosScanner(),
               AndroidScanner(),
               WebScanner(),
               BackendScanner(),
               AiIdeScanner(),
               SystemScanner(),
             ],
           ) {
    _executor =
        cleanupExecutor ??
        CleanupExecutor(
          nativeBridge: this.nativeBridge,
          settingsStore: _settingsStore,
        );
  }

  final DiskService _disk;
  final NativeBridgeClient nativeBridge;
  final SettingsStore _settingsStore;
  final ProjectGuard _projectGuard;
  final ScannerRunner _scannerRunner;
  final UpdateService updateService;
  late final CleanupExecutor _executor;

  AppSettings settings = const AppSettings();
  bool isInitialized = false;
  bool isScanning = false;
  bool isCleaning = false;
  bool hasFullDiskAccess = false;
  UpdateInfo? availableUpdate;
  String scanStatusText = 'Ready to scan';
  double scanProgress = 0;
  DateTime? lastScannedAt;

  DiskSpaceInfo diskSpace = DiskSpaceInfo.empty;
  ActiveVersionSnapshot activeVersions = ActiveVersionSnapshot.empty;
  List<CleanupItem> items = const [];
  final Set<String> selectedIds = {};
  final List<CommandQueueEntry> commandQueue = [];
  List<HistoryEntry> history = const [];
  CleanupBatchResult? lastBatchResult;

  NavDestination activeNav = NavDestination.overview;

  List<String> discoveredProjectRoots = const [];

  Future<void> initialize({bool autoScan = true}) async {
    settings = await _settingsStore.load();
    history = await _settingsStore.loadHistory();
    hasFullDiskAccess = await nativeBridge.checkFullDiskAccess();
    diskSpace = await nativeBridge.getDiskSpace();
    discoveredProjectRoots = ProjectGuard.discoverDefaultProjectRoots();
    isInitialized = true;
    notifyListeners();

    if (autoScan && !settings.needsDisclaimer && !settings.needsWalkthrough) {
      await runScan();
    }
  }

  void setNav(NavDestination dest) {
    if (activeNav == dest) return;
    activeNav = dest;
    notifyListeners();
  }

  Future<void> acceptDisclaimerAndRoots(List<String> chosenRoots) async {
    settings = settings.copyWith(
      acceptedDisclaimerVersion: AppConstants.disclaimerVersion,
      onboardingCompleted: true,
      projectRoots: chosenRoots,
    );
    await _settingsStore.save(settings);
    notifyListeners();
  }

  Future<void> completeWalkthrough({bool scanIfNeeded = false}) async {
    settings = settings.copyWith(walkthroughCompleted: true);
    await _settingsStore.save(settings);
    notifyListeners();
    if (scanIfNeeded && lastScannedAt == null && !isScanning) {
      await runScan();
    }
  }

  Future<void> updateThemePreference(ThemePreference pref) async {
    settings = settings.copyWith(themePreference: pref);
    await _settingsStore.save(settings);
    notifyListeners();
  }

  Future<void> updateDarkVariant(DarkVariant variant) async {
    settings = settings.copyWith(darkVariant: variant);
    await _settingsStore.save(settings);
    notifyListeners();
  }

  Future<void> updateDeletionMode(DeletionMode mode) async {
    settings = settings.copyWith(deletionMode: mode);
    await _settingsStore.save(settings);
    notifyListeners();
  }

  Future<void> addProjectRoot(String path) async {
    if (settings.projectRoots.contains(path)) return;
    settings = settings.copyWith(
      projectRoots: [...settings.projectRoots, path],
    );
    await _settingsStore.save(settings);
    notifyListeners();
  }

  Future<void> removeProjectRoot(String path) async {
    settings = settings.copyWith(
      projectRoots: settings.projectRoots.where((p) => p != path).toList(),
    );
    await _settingsStore.save(settings);
    notifyListeners();
  }

  Future<void> refreshFullDiskAccess() async {
    hasFullDiskAccess = await nativeBridge.checkFullDiskAccess();
    notifyListeners();
  }

  /// Manual-only update check against GitHub Releases. Never runs automatically.
  Future<UpdateCheckResult> checkForUpdates() async {
    final result = await updateService.checkForUpdate();
    if (result.ok) {
      availableUpdate = result.update;
      notifyListeners();
    }
    return result;
  }

  Future<UpdateInstallResult> installUpdate(
    UpdateInfo info, {
    required void Function(UpdateProgress progress) onProgress,
  }) => updateService.downloadAndInstall(info, onProgress: onProgress);

  Future<void> runScan() async {
    if (isScanning) return;
    isScanning = true;
    scanProgress = 0;
    scanStatusText = 'Checking disk & active projects...';
    notifyListeners();

    diskSpace = await nativeBridge.getDiskSpace();
    hasFullDiskAccess = await nativeBridge.checkFullDiskAccess();
    activeVersions = await _projectGuard.analyze(
      projectRoots: settings.projectRoots,
    );

    final ctx = ScanContext(
      disk: _disk,
      activeVersions: activeVersions,
      projectRoots: settings.projectRoots,
      staleDaysThreshold: settings.staleDaysThreshold,
    );

    items = await _scannerRunner.runAll(
      ctx,
      onProgress: (cat, done, total) {
        scanProgress = done / total;
        scanStatusText = 'Scanned ${cat.label} ($done/$total)';
        notifyListeners();
      },
    );

    // Default selection: only safe user-permission items.
    selectedIds
      ..clear()
      ..addAll(items.where((i) => i.isDefaultSelected).map((i) => i.id));

    lastScannedAt = DateTime.now();
    scanStatusText = 'Found ${items.length} items';
    isScanning = false;
    notifyListeners();
  }

  void toggleSelection(String id) {
    final item = items.where((e) => e.id == id).firstOrNull;
    if (item == null || !item.isSelectable) return;
    if (selectedIds.contains(id)) {
      selectedIds.remove(id);
    } else {
      selectedIds.add(id);
    }
    notifyListeners();
  }

  void selectSafeInCategory(CleanupCategory category) {
    for (final item in items) {
      if (item.category == category && item.isDefaultSelected) {
        selectedIds.add(item.id);
      }
    }
    notifyListeners();
  }

  void clearSelection() {
    selectedIds.clear();
    notifyListeners();
  }

  void addToCommandQueue(CleanupItem item, String reason) {
    if (commandQueue.any((e) => e.item.id == item.id)) return;
    commandQueue.add(
      CommandQueueEntry(item: item, reason: reason, addedAt: DateTime.now()),
    );
    notifyListeners();
  }

  void removeFromCommandQueue(String itemId) {
    commandQueue.removeWhere((e) => e.item.id == itemId);
    notifyListeners();
  }

  List<CleanupItem> get selectedItems =>
      items.where((i) => selectedIds.contains(i.id)).toList();

  int get selectedBytes =>
      selectedItems.fold<int>(0, (sum, i) => sum + i.sizeBytes);

  int get totalReclaimableBytes => items
      .where((i) => i.isSelectable)
      .fold<int>(0, (sum, i) => sum + i.sizeBytes);

  int get duplicateBytes => items
      .where((i) => i.isDuplicate)
      .fold<int>(0, (sum, i) => sum + i.sizeBytes);

  int get duplicateCount => items.where((i) => i.isDuplicate).length;

  List<CleanupItem> itemsForCategory(CleanupCategory cat) =>
      items.where((i) => i.category == cat).toList();

  int bytesForCategory(CleanupCategory cat) =>
      itemsForCategory(cat).fold<int>(0, (sum, i) => sum + i.sizeBytes);

  Future<CleanupBatchResult> cleanItems(List<CleanupItem> targets) async {
    isCleaning = true;
    notifyListeners();
    try {
      final result = await _executor.execute(
        items: targets,
        mode: settings.deletionMode,
      );
      lastBatchResult = result;
      final queuedIds = result.queuedEntries.map((e) => e.item.id).toSet();
      final succeededIds = targets
          .map((t) => t.id)
          .where((id) => !queuedIds.contains(id))
          .toSet();
      if (succeededIds.isNotEmpty) {
        commandQueue.removeWhere((e) => succeededIds.contains(e.item.id));
      }
      for (final q in result.queuedEntries) {
        addToCommandQueue(q.item, q.reason);
      }
      history = await _settingsStore.loadHistory();
      await runScan();
      return result;
    } finally {
      isCleaning = false;
      notifyListeners();
    }
  }
}
