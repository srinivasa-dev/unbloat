# Architecture Overview

Unbloat follows a clean, offline-first layered architecture:

```text
Flutter UI (MVVM, Material 3 flat pastel themes: System / Light / Slate / Pure Black)
   |
   +--> AppController (ChangeNotifier)
   |       +--> SettingsStore (~/Library/Application Support/Unbloat/settings.json)
   |       +--> HistoryStore  (~/Library/Application Support/Unbloat/history.jsonl)
   |
   +--> ScannerRunner (parallel, non-blocking, timeout-safe)
   |       +--> 9 Scanner modules (Everyday/Business, Gaming, Design, iOS, Android, Web, Backend, AI/IDE, System)
   |       +--> ProjectGuard (protects active Gradle, Flutter NDK, Node, Ruby, Android Studio versions)
   |
   +--> CommandBuilder (shell-escaped dry-run + delete + exportable .sh)
   |
   +--> CleanupExecutor (Trash-first, Permanent override, Official CLI, Allowlisted Admin, Command Queue fallback)
           |
           +--> NativeBridge.swift (MethodChannel: dev.srinivasa.unbloat/native)
                   - checkFullDiskAccess
                   - openFullDiskAccessSettings
                   - revealInFinder
                   - moveToTrash (FileManager.trashItem)
                   - getDiskSpace (volumeAvailableCapacityForImportantUsageKey)
                   - runPrivilegedCommand (strict allowlist + NSAppleScript admin prompt)
```

## Key Design Decisions

- **No network layer:** No HTTP package, no `com.apple.security.network.client` entitlement.
- **No root GUI:** Only narrow allowlisted actions execute with administrator privileges via macOS's native prompt.
- **Zero-crash sizing:** `DiskService` uses `du -sk` with per-path timeouts and handles `EPERM`/`ENOENT` gracefully so scans never hang on mounted simulator volumes or TCC-protected folders.
- **Theme system:** Light, Dark (Slate), and Dark (Pure Black OLED) implemented in `lib/theme/unbloat_theme.dart` via `ThemeExtension<UnbloatColors>`.
