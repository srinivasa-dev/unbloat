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
           +--> NativeBridge (MainFlutterWindow.swift, MethodChannel: dev.srinivasa.unbloat/native)
                   - checkFullDiskAccess (real TCC read probes)
                   - openFullDiskAccessSettings (modern extension URL with legacy fallback)
                   - getAppBundlePath
                   - revealAppInFinder
                   - revealInFinder
                   - moveToTrash (FileManager.trashItem)
                   - getDiskSpace (volumeAvailableCapacityForImportantUsageKey)
                   - runPrivilegedCommand (strict allowlist + NSAppleScript admin prompt)
                   - checkForUpdate (manual-only HTTPS check against GitHub manifest/API)
                   - downloadAndInstallUpdate (SHA-256 verified DMG download + detached atomic swap)
```

## Key Design Decisions

- **Offline-first with manual updates:** No analytics, no telemetry, and no background requests. The sole network code is the user-initiated updater in `MainFlutterWindow.swift` (native `URLSession` + `CryptoKit.SHA256`, no Dart HTTP packages).
- **No root GUI:** Only narrow allowlisted actions execute with administrator privileges via macOS's native prompt.
- **Zero-crash sizing:** `DiskService` uses `du -sk` with per-path timeouts and handles `EPERM`/`ENOENT` gracefully so scans never hang on mounted simulator volumes or TCC-protected folders.
- **Theme system:** Light, Dark (Slate), and Dark (Pure Black OLED) implemented in `lib/theme/unbloat_theme.dart` via `ThemeExtension<UnbloatColors>`, with distinct elevated modal surfaces, stronger borders, shadows, and a frosted backdrop overlay (`showUnbloatDialog`).
