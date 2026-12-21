import 'package:flutter/foundation.dart';

enum CleanupCategory {
  everydayBusiness(
    id: 'everyday',
    label: 'Everyday & Business',
    shortLabel: 'Everyday',
    description: 'Office suites, Slack, Teams, Zoom, cloud drive caches, Spotify, old installers, and leftover folders from uninstalled apps.',
  ),
  gaming(
    id: 'gaming',
    label: 'Gaming',
    shortLabel: 'Gaming',
    description: 'Steam shaders and caches, Epic, Battle.net, Riot, Minecraft logs, CrossOver/Whisky bottles, emulators, and game engine caches. Saves and ROMs are never touched.',
  ),
  design(
    id: 'design',
    label: 'UI/UX & Design',
    shortLabel: 'Design',
    description: 'Figma, Sketch, Adobe Creative Cloud media caches, After Effects disk cache, Affinity, Blender, font caches, and screenshot tool caches.',
  ),
  ios(
    id: 'ios',
    label: 'Mobile & iOS',
    shortLabel: 'iOS',
    description: 'iOS Simulator runtimes (including duplicate Cryptex + AssetsV2 detection), devices, Xcode DerivedData, DeviceSupport, dyld cache, and CocoaPods.',
  ),
  android(
    id: 'android',
    label: 'Android & Flutter',
    shortLabel: 'Android',
    description: 'Android AVDs, NDKs (protecting Flutter defaults), orphan system images, old Android Studio versions, Gradle caches/wrappers, and Dart/Flutter caches.',
  ),
  web(
    id: 'web',
    label: 'Web & Node',
    shortLabel: 'Web',
    description: 'npm, yarn, pnpm, Bun, old nvm Node versions, Playwright/Puppeteer/Chrome-headless, browser caches, and stale project artifacts.',
  ),
  backend(
    id: 'backend',
    label: 'Backend & Docker',
    shortLabel: 'Backend',
    description: 'Docker, Colima, Homebrew, Python, Rust, Go, JVM/Maven, Ruby, PHP, .NET, database/API logs, and cloud CLI caches.',
  ),
  aiIde(
    id: 'ai_ide',
    label: 'AI Tools & IDEs',
    shortLabel: 'AI & IDE',
    description: 'Codex, Antigravity, Claude Code & Desktop, Cursor, Windsurf, Copilot, Gemini CLI, Ollama, HuggingFace, LM Studio, VS Code, and JetBrains caches.',
  ),
  system(
    id: 'system',
    label: 'System Bloat',
    shortLabel: 'System',
    description: 'Time Machine local snapshots, /private/var/folders clones, system/user logs, MobileSync backups, Trash, and read-only macOS asset visibility.',
  );

  const CleanupCategory({
    required this.id,
    required this.label,
    required this.shortLabel,
    required this.description,
  });

  final String id;
  final String label;
  final String shortLabel;
  final String description;
}

enum SafetyLevel {
  safe('Safe'),
  checkFirst('Check First'),
  protectedKeep('Protected · Keep'),
  systemManaged('System-Managed');

  const SafetyLevel(this.label);
  final String label;
}

enum PrivilegeLevel {
  user('Standard'),
  officialCli('Official CLI'),
  admin('Admin Required'),
  fullDiskAccess('Full Disk Access'),
  readOnly('Read-Only');

  const PrivilegeLevel(this.label);
  final String label;
}

enum DeletionMode {
  trash('Move to Trash'),
  permanent('Permanent Delete');

  const DeletionMode(this.label);
  final String label;
}

enum ThemePreference {
  system('System'),
  light('Light'),
  dark('Dark');

  const ThemePreference(this.label);
  final String label;
}

enum DarkVariant {
  slate('Slate'),
  pureBlack('Pure Black');

  const DarkVariant(this.label);
  final String label;
}

@immutable
class CleanupItem {
  const CleanupItem({
    required this.id,
    required this.category,
    required this.title,
    required this.subtitle,
    required this.paths,
    required this.sizeBytes,
    required this.safety,
    required this.privilege,
    required this.reason,
    this.deleteCommand,
    this.dryRunCommand,
    this.adminCommandId,
    this.cliExecutable,
    this.cliArgs,
    this.lastUsedAt,
    this.duplicateGroup,
    this.isDuplicate = false,
    this.tags = const [],
  });

  final String id;
  final CleanupCategory category;
  final String title;
  final String subtitle;
  final List<String> paths;
  final int sizeBytes;
  final SafetyLevel safety;
  final PrivilegeLevel privilege;
  final String reason;

  /// Copyable shell command shown in Command Queue / inline fallback.
  final String? deleteCommand;
  final String? dryRunCommand;

  /// If non-null, maps to a strictly allowlisted command in MainFlutterWindow.swift.
  final String? adminCommandId;

  /// Direct executable + arguments for official CLI actions (no shell interpolation).
  final String? cliExecutable;
  final List<String>? cliArgs;

  final DateTime? lastUsedAt;
  final String? duplicateGroup;
  final bool isDuplicate;
  final List<String> tags;

  bool get isSelectable =>
      safety != SafetyLevel.protectedKeep &&
      safety != SafetyLevel.systemManaged &&
      privilege != PrivilegeLevel.readOnly;

  bool get isDefaultSelected =>
      isSelectable &&
      safety == SafetyLevel.safe &&
      privilege == PrivilegeLevel.user;

  bool get usesCli => privilege == PrivilegeLevel.officialCli;
  bool get needsAdmin => privilege == PrivilegeLevel.admin;
  bool get needsFullDiskAccess => privilege == PrivilegeLevel.fullDiskAccess;

  String get displayPath => paths.isEmpty
      ? ''
      : (paths.length == 1
            ? paths.first
            : '${paths.first} (+${paths.length - 1} more)');
}

@immutable
class DiskSpaceInfo {
  const DiskSpaceInfo({
    required this.totalBytes,
    required this.usedBytes,
    required this.availableBytes,
  });

  final int totalBytes;
  final int usedBytes;
  final int availableBytes;

  static const empty = DiskSpaceInfo(
    totalBytes: 0,
    usedBytes: 0,
    availableBytes: 0,
  );
}

@immutable
class CommandQueueEntry {
  const CommandQueueEntry({
    required this.item,
    required this.reason,
    required this.addedAt,
  });

  final CleanupItem item;
  final String reason;
  final DateTime addedAt;
}

@immutable
class HistoryEntry {
  const HistoryEntry({
    required this.timestamp,
    required this.title,
    required this.categoryId,
    required this.mode,
    required this.estimatedBytes,
    required this.actualFreedBytes,
    required this.status,
    this.error,
  });

  final DateTime timestamp;
  final String title;
  final String categoryId;
  final String mode;
  final int estimatedBytes;
  final int actualFreedBytes;
  final String status;
  final String? error;

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toIso8601String(),
    'title': title,
    'categoryId': categoryId,
    'mode': mode,
    'estimatedBytes': estimatedBytes,
    'actualFreedBytes': actualFreedBytes,
    'status': status,
    if (error != null) 'error': error,
  };

  factory HistoryEntry.fromJson(Map<String, dynamic> json) => HistoryEntry(
    timestamp:
        DateTime.tryParse(json['timestamp'] as String? ?? '') ?? DateTime.now(),
    title: json['title'] as String? ?? 'Unknown item',
    categoryId: json['categoryId'] as String? ?? 'system',
    mode: json['mode'] as String? ?? 'trash',
    estimatedBytes: (json['estimatedBytes'] as num?)?.toInt() ?? 0,
    actualFreedBytes: (json['actualFreedBytes'] as num?)?.toInt() ?? 0,
    status: json['status'] as String? ?? 'unknown',
    error: json['error'] as String?,
  );
}

@immutable
class CleanupBatchResult {
  const CleanupBatchResult({
    required this.succeededCount,
    required this.queuedCount,
    required this.estimatedBytesFreed,
    required this.actualBytesFreed,
    required this.queuedEntries,
    required this.errors,
  });

  final int succeededCount;
  final int queuedCount;
  final int estimatedBytesFreed;
  final int actualBytesFreed;
  final List<CommandQueueEntry> queuedEntries;
  final List<String> errors;
}

String formatBytes(int bytes, {bool decimal = true}) {
  if (bytes <= 0) return '0 B';
  final unit = decimal ? 1000 : 1024;
  final suffixes = decimal
      ? const ['B', 'KB', 'MB', 'GB', 'TB']
      : const ['B', 'KiB', 'MiB', 'GiB', 'TiB'];
  var value = bytes.toDouble();
  var index = 0;
  while (value >= unit && index < suffixes.length - 1) {
    value /= unit;
    index++;
  }
  final decimals = index <= 1 ? 0 : (value >= 100 ? 0 : 1);
  return '${value.toStringAsFixed(decimals)} ${suffixes[index]}';
}
