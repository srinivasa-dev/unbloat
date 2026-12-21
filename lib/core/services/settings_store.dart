import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../app_constants.dart';
import '../models/cleanup_item.dart';

class AppSettings {
  const AppSettings({
    this.acceptedDisclaimerVersion = 0,
    this.onboardingCompleted = false,
    this.walkthroughCompleted = false,
    this.themePreference = ThemePreference.system,
    this.darkVariant = DarkVariant.slate,
    this.deletionMode = DeletionMode.trash,
    this.projectRoots = const [],
    this.staleDaysThreshold = 30,
  });

  final int acceptedDisclaimerVersion;
  final bool onboardingCompleted;
  final bool walkthroughCompleted;
  final ThemePreference themePreference;
  final DarkVariant darkVariant;
  final DeletionMode deletionMode;
  final List<String> projectRoots;
  final int staleDaysThreshold;

  bool get needsDisclaimer =>
      acceptedDisclaimerVersion < AppConstants.disclaimerVersion;

  bool get needsWalkthrough => !needsDisclaimer && !walkthroughCompleted;

  AppSettings copyWith({
    int? acceptedDisclaimerVersion,
    bool? onboardingCompleted,
    bool? walkthroughCompleted,
    ThemePreference? themePreference,
    DarkVariant? darkVariant,
    DeletionMode? deletionMode,
    List<String>? projectRoots,
    int? staleDaysThreshold,
  }) => AppSettings(
    acceptedDisclaimerVersion:
        acceptedDisclaimerVersion ?? this.acceptedDisclaimerVersion,
    onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    walkthroughCompleted: walkthroughCompleted ?? this.walkthroughCompleted,
    themePreference: themePreference ?? this.themePreference,
    darkVariant: darkVariant ?? this.darkVariant,
    deletionMode: deletionMode ?? this.deletionMode,
    projectRoots: projectRoots ?? this.projectRoots,
    staleDaysThreshold: staleDaysThreshold ?? this.staleDaysThreshold,
  );

  Map<String, dynamic> toJson() => {
    'acceptedDisclaimerVersion': acceptedDisclaimerVersion,
    'onboardingCompleted': onboardingCompleted,
    'walkthroughCompleted': walkthroughCompleted,
    'themePreference': themePreference.name,
    'darkVariant': darkVariant.name,
    'deletionMode': deletionMode.name,
    'projectRoots': projectRoots,
    'staleDaysThreshold': staleDaysThreshold,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
    acceptedDisclaimerVersion:
        (json['acceptedDisclaimerVersion'] as num?)?.toInt() ?? 0,
    onboardingCompleted: json['onboardingCompleted'] as bool? ?? false,
    walkthroughCompleted: json['walkthroughCompleted'] as bool? ?? false,
    themePreference: ThemePreference.values.firstWhere(
      (e) => e.name == json['themePreference'],
      orElse: () => ThemePreference.system,
    ),
    darkVariant: DarkVariant.values.firstWhere(
      (e) => e.name == json['darkVariant'],
      orElse: () => DarkVariant.slate,
    ),
    deletionMode: DeletionMode.values.firstWhere(
      (e) => e.name == json['deletionMode'],
      orElse: () => DeletionMode.trash,
    ),
    projectRoots:
        (json['projectRoots'] as List<dynamic>?)
            ?.whereType<String>()
            .toList() ??
        const [],
    staleDaysThreshold: (json['staleDaysThreshold'] as num?)?.toInt() ?? 30,
  );
}

class SettingsStore {
  SettingsStore({this._baseDirOverride});

  final Directory? _baseDirOverride;

  Future<Directory> _resolveDir() async {
    if (_baseDirOverride != null) {
      if (!_baseDirOverride.existsSync()) {
        _baseDirOverride.createSync(recursive: true);
      }
      return _baseDirOverride;
    }
    try {
      final support = await getApplicationSupportDirectory();
      final dir = Directory(p.join(support.path, AppConstants.appName));
      if (!dir.existsSync()) dir.createSync(recursive: true);
      return dir;
    } catch (_) {
      final home = Platform.environment['HOME'] ?? Directory.systemTemp.path;
      final dir = Directory(
        p.join(home, 'Library/Application Support/Unbloat'),
      );
      if (!dir.existsSync()) dir.createSync(recursive: true);
      return dir;
    }
  }

  Future<AppSettings> load() async {
    try {
      final dir = await _resolveDir();
      final file = File(p.join(dir.path, 'settings.json'));
      if (!file.existsSync()) return const AppSettings();
      final decoded = jsonDecode(file.readAsStringSync());
      if (decoded is Map<String, dynamic>) {
        return AppSettings.fromJson(decoded);
      }
    } catch (_) {}
    return const AppSettings();
  }

  Future<void> save(AppSettings settings) async {
    try {
      final dir = await _resolveDir();
      final file = File(p.join(dir.path, 'settings.json'));
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(settings.toJson()),
      );
    } catch (_) {}
  }

  Future<List<HistoryEntry>> loadHistory() async {
    try {
      final dir = await _resolveDir();
      final file = File(p.join(dir.path, 'history.jsonl'));
      if (!file.existsSync()) return const [];
      final lines = file.readAsLinesSync();
      final out = <HistoryEntry>[];
      for (final line in lines.reversed) {
        if (line.trim().isEmpty) continue;
        try {
          final json = jsonDecode(line) as Map<String, dynamic>;
          out.add(HistoryEntry.fromJson(json));
        } catch (_) {}
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  Future<void> appendHistory(HistoryEntry entry) async {
    try {
      final dir = await _resolveDir();
      final file = File(p.join(dir.path, 'history.jsonl'));
      await file.writeAsString(
        '${jsonEncode(entry.toJson())}\n',
        mode: FileMode.append,
      );
    } catch (_) {}
  }
}
