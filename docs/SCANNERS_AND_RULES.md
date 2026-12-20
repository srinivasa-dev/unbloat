# Complete Scanners & Rules Reference

Every rule in Unbloat has a **SafetyLevel** (`safe`, `checkFirst`, `protectedKeep`, `systemManaged`) and a **PrivilegeLevel** (`user`, `officialCli`, `admin`, `fullDiskAccess`, `readOnly`). Items marked `checkFirst` are **never** auto-selected.

## 1. Everyday & Business (`lib/scanners/everyday_business_scanner.dart`)
- **Chat & Meetings (caches/logs only):** Slack, Microsoft Teams, Discord, Zoom logs (`safe`), Zoom local recordings (`checkFirst`), Telegram/WhatsApp caches (`checkFirst`), Notion, Linear.
- **Office & Cloud Drives:** OneDrive cache/logs, Google DriveFS `content_cache` (`checkFirst`), Dropbox `.dropbox/cache`, Microsoft Office caches, Mail Downloads (`fullDiskAccess` + `checkFirst`).
- **Media:** Spotify cache, Stremio `stremio-cache`, VLC cache.
- **Mac Clutter:** `~/Downloads` old `.dmg`/`.pkg`/`.iso`/`.zip` (>100 MB, >30 days), DiagnosticReports/CrashReporter logs, uninstalled app leftovers (`checkFirst`).
- **Never touched:** synced documents, mail bodies, chat databases, login tokens.

## 2. Gaming (`lib/scanners/gaming_scanner.dart`)
- **Steam:** `appcache`, `depotcache`, `logs`, `htmlcache`, `steamapps/downloading`, `steamapps/shadercache` (`safe`); installed games under `steamapps/common` (`checkFirst`). **Never touches `userdata/` or saves.**
- **Epic / Battle.net / Riot:** Launcher webcaches & logs (`safe`).
- **Minecraft:** logs & crash-reports (`safe`), `assets` / old `versions` (`checkFirst`). **Never touches `saves/` or `worlds/`.**
- **CrossOver / Whisky:** Caches (`safe`), bottles (`checkFirst`).
- **Emulators:** OpenEmu, Dolphin, PCSX2, RPCS3, RetroArch shader/temp caches (`safe`). **Never touches ROMs, BIOS, or saves.**
- **Game Engines:** Unity/Unreal/Godot caches (`safe`), Unity Asset Store (`checkFirst`).

## 3. UI/UX & Design (`lib/scanners/design_scanner.dart`)
- **Figma Desktop:** Cache, Code Cache, GPUCache, FontCache (`safe`).
- **Sketch:** Caches (`safe`), Autosave Information (`checkFirst`).
- **Adobe:** Creative Cloud Media Cache, Peak Files, PTX, CameraRaw cache, After Effects Disk Cache (`safe`), Premiere Auto-Save (`checkFirst`). **Never touches `.psd`/`.ai`/`.xd` project files.**
- **Affinity / Blender / Rive / Framer / Zeplin / Principle:** Render/temp caches (`safe`).
- **Fonts & Screenshot Tools:** `com.apple.ATS` (`safe` / `admin` w/ `atsutil` command), CleanShot X, Shottr, ImageOptim, ScreenFlow, Loom, OBS caches. **Never touches `~/Library/Fonts` or exports.**

## 4. Mobile & iOS (`lib/scanners/ios_scanner.dart`)
- **Simulator Runtimes:** `xcrun simctl runtime list -j` cross-checked against `/Library/Developer/CoreSimulator/Cryptex/Images/bundle/*` and `/System/Library/AssetsV2/com_apple_MobileAsset_iOSSimulatorRuntime/*` to flag duplicate DMGs. Uses official `xcrun simctl runtime delete <UUID>`.
- **Simulator Devices:** `~/Library/Developer/CoreSimulator/Devices/*` + `xcrun simctl delete unavailable`.
- **Xcode & CocoaPods:** `DerivedData`, `iOS/watchOS/tvOS/visionOS DeviceSupport`, `Archives` (`checkFirst`), `/Library/Developer/CoreSimulator/Caches/dyld` (`admin` + `sudo` command), CocoaPods caches.

## 5. Android & Flutter (`lib/scanners/android_scanner.dart`)
- **AVDs:** `~/.android/avd/*.avd` (`checkFirst`).
- **NDK:** `~/Library/Android/sdk/ndk/*` — protects Flutter's default `ndkVersion` parsed from `FlutterExtension.kt`.
- **System Images / Platforms / Build Tools:** Flags orphan system images not referenced by any AVD.
- **Old Android Studio:** Compares `CFBundleVersion` of `/Applications/Android Studio.app` against `~/Library/{Caches,Application Support,Logs}/Google/AndroidStudio*`.
- **Gradle:** `~/.gradle/caches/*`, `daemon/*`, and `wrapper/dists/*` (protects versions referenced by opted-in project roots).
- **Flutter / Dart / RN / KMP:** `~/.pub-cache`, `~/.dartServer`, `~/.expo`, `~/.konan`, stale project `build/`.

## 6. Web & Frontend (`lib/scanners/web_scanner.dart`)
- **Package managers:** `~/.npm/{_cacache,_npx,_logs}`, yarn, pnpm (`pnpm store prune`), Bun/Corepack, `node-gyp`, `typescript`, Deno, esbuild. **Never touches `~/.npmrc` or auth tokens.**
- **Node managers:** Old `~/.nvm/versions/node/*`, `~/.fnm`, `~/.volta` (`checkFirst`, protects active/default).
- **Headless browsers & E2E:** Playwright, Puppeteer, Cypress, `Chrome-headless`.
- **Browsers:** Chrome, Arc, Firefox, Brave, Edge, Safari caches (**never touches profiles, bookmarks, or passwords**).
- **Opt-in project roots:** Stale `node_modules` (`checkFirst`), `.next/cache`, `.turbo`, `.vite`, `.parcel-cache`, `dist`.

## 7. Backend, DevOps & Data (`lib/scanners/backend_scanner.dart`)
- **Containers:** Docker Desktop (`docker system df` + `prune`), Colima, OrbStack, Podman, Rancher Desktop.
- **Homebrew:** `brew cleanup --prune=all`.
- **Languages:** Python (`pip`, `uv`, `poetry`, `mypy`, `ruff`, `conda`, stale `.venv`), Rust (`cargo` caches, stale `target/`), Go (`go-build`, `pkg/mod`), JVM (`~/.m2`, `~/.ivy2`, `~/.sbt`), Ruby/PHP/Elixir/.NET.
- **Databases / API / Cloud CLI:** PostgreSQL logs (`admin`), pgAdmin/Postman logs, Terraform/kubectl/AWS/gcloud/Helm caches. **Never touches DB `data/` tables, `~/.aws/credentials`, `~/.kube/config`, or `~/.ssh`.**

## 8. AI Tools & IDEs (`lib/scanners/ai_ide_scanner.dart`)
- **Codex:** `~/.cache/codex-runtimes`, `~/Library/Caches/Codex`.
- **Antigravity / Gemini CLI:** `~/.gemini/antigravity-backup`, `~/.gemini/*/browser_recordings`, `~/.gemini/tmp`, `~/Library/Caches/com.google.antigravity`, `antigravity-updater`. **Never deletes active `conversations/` or `brain/` automatically.**
- **Claude (Claude Code & Desktop):** `~/Library/Caches/com.anthropic.claudefordesktop*`, `~/Library/Application Support/Claude/{Cache,Code Cache,GPUCache,logs}`, `~/.claude/cache`, `~/.claude/logs`, `~/.claude/shell-snapshots`, `~/.cache/claude*` (**never** touches auth, config, or user project files).
- **Other AI IDEs & CLIs:** Cursor (`Cache`, `CachedData`, `CachedExtensionVSIXs`), Windsurf (`Codeium`), GitHub Copilot caches, OpenCode/Aider caches.
- **Local AI Models:** `~/.ollama/models`, `~/.cache/huggingface/hub`, `~/.lmstudio/models`, `~/.cache/whisper`, `~/.cache/torch` (`checkFirst` — never auto-selected).
- **General IDEs & Dev Apps:** VS Code caches/VSIXs, JetBrains old IDE caches, `GoogleUpdater/crx_cache`, Arduino15.

## 9. macOS System (`lib/scanners/system_scanner.dart`)
- Time Machine local snapshots (`tmutil listlocalsnapshots /`).
- `/private/var/folders/*/X` (`Chrome.code_sign_clone`).
- `~/Library/Logs/*`, `/Library/Caches/*` (`admin`).
- `~/Library/Application Support/MobileSync/Backup` (`fullDiskAccess` + `checkFirst`).
- Read-only visibility for `/System/Library/AssetsV2/com_apple_MobileAsset_UAF_*`.
- `~/.Trash`.
