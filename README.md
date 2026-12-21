<p align="center">
  <img src="docs/brand/readme-banner.png" width="100%" alt="Unbloat — Find and clean hidden macOS System Data offline" />
</p>

<p align="center">
  <a href="https://github.com/srinivasa-dev/unbloat/raw/main/releases/v0.2.0/Unbloat-v0.2.0-macOS.dmg">
    <img alt="Download Unbloat v0.2.0 for macOS" src="https://img.shields.io/badge/Download%20for%20macOS-v0.2.0%20(.dmg%20%C2%B7%2019%20MB)-1D6B46?style=for-the-badge&logo=apple&logoColor=white" />
  </a>
  &nbsp;
  <a href="https://github.com/srinivasa-dev/unbloat/releases">
    <img alt="All Releases" src="https://img.shields.io/badge/All%20Releases-GitHub-2B2E35?style=for-the-badge&logo=github&logoColor=white" />
  </a>
  &nbsp;
  <a href="https://unbloat.srinivasa.dev">
    <img alt="Website" src="https://img.shields.io/badge/Website-unbloat.srinivasa.dev-235D96?style=for-the-badge" />
  </a>
</p>

<p align="center">
  <a href="LICENSE"><img alt="License" src="https://img.shields.io/badge/license-Apache%202.0-green?style=flat-square" /></a>
  <img alt="Platform" src="https://img.shields.io/badge/platform-macOS%2013%2B-informational?style=flat-square" />
  <img alt="Offline" src="https://img.shields.io/badge/scanning-100%25%20offline-brightgreen?style=flat-square" />
  <a href="https://github.com/srinivasa-dev/unbloat/releases"><img alt="Downloads" src="https://img.shields.io/github/downloads/srinivasa-dev/unbloat/total?style=flat-square&label=downloads&color=blue" /></a>
  <a href="releases/v0.2.0/SHA256SUMS.txt"><img alt="SHA-256 Checksum" src="https://img.shields.io/badge/checksum-SHA--256-lightgrey?style=flat-square" /></a>
</p>

## Download & Install

**Direct download:** [Unbloat-v0.2.0-macOS.dmg](https://github.com/srinivasa-dev/unbloat/raw/main/releases/v0.2.0/Unbloat-v0.2.0-macOS.dmg) (`19 MB` · macOS 13+ · [SHA-256](releases/v0.2.0/SHA256SUMS.txt) · [All Releases](https://github.com/srinivasa-dev/unbloat/releases))

1. Open `Unbloat-v0.2.0-macOS.dmg` and drag **Unbloat** into `/Applications`.
2. Double-click **Unbloat** once. Because this is a free, unsigned open-source build (no paid Apple Developer notarization yet), macOS shows *"Apple could not verify Unbloat is free of malware"*. Click **Done** (do **not** click Move to Bin).
3. Allow it once using either method:
   - **System Settings (no Terminal):** Open **System Settings -> Privacy & Security**, scroll down to **Security**, click **Open Anyway** next to Unbloat, and confirm with Touch ID or your password.
   - **Terminal (fastest):**
     ```bash
     xattr -dr com.apple.quarantine /Applications/Unbloat.app
     open /Applications/Unbloat.app
     ```
4. After that first approval, Unbloat opens normally every time.

*(Optional: you can also avoid the Gatekeeper popup completely by building from source locally below.)*

**Unbloat** is an open-source Flutter desktop app for macOS built for everyday users, business laptops, gamers, UI/UX designers, and mobile/web/backend developers. It scans the hidden folders macOS groups under "System Data", protects active project versions, defaults to **Move to Trash**, and gives you copyable Terminal commands whenever macOS blocks direct deletion.

## Why is your macOS System Data always so high?

Open **System Settings -> General -> Storage** and there is a good chance 60 GB to 150 GB sits under one grey bar labeled **System Data**. Finder does not tell you what lives inside it because most of it sits in hidden places like `~/Library`, `/Library`, `/System/Library/AssetsV2`, and dot-folders in your home directory.

On the Mac that inspired this project, **118 GB** of bloat was sitting quietly in places like these:

| What was eating the disk | Where macOS hid it | Size |
|---|---|---|
| 6 iOS Simulator runtimes (3 duplicated twice) | `/Library/Developer/CoreSimulator/Cryptex` + `/System/Library/AssetsV2` | ~65 GB |
| Gradle caches and 10 old wrapper versions | `~/.gradle/caches` + `~/.gradle/wrapper/dists` | 19 GB |
| Unused Android tablet AVD and old NDK 26.3 | `~/.android/avd` + `~/Library/Android/sdk` | 10 GB |
| Old AI browser recordings and backup folder | `~/.gemini/antigravity*` | 9.5 GB |
| Xcode iOS DeviceSupport and DerivedData | `~/Library/Developer/Xcode` | 7.1 GB |
| Headless Chrome, Stremio cache, old Android Studio | `~/Library/Application Support` & `~/Library/Caches` | ~9.6 GB |

For non-developers, the same grey bar fills up with Slack, Teams, Zoom recordings, OneDrive/DriveFS caches, Spotify, Steam shaders and old games, Adobe/Figma media caches, Mail attachments, leftover folders from uninstalled apps, and old `.dmg` installers in Downloads.

## What Unbloat checks

Unbloat runs 9 modular local scanners (see [docs/SCANNERS_AND_RULES.md](docs/SCANNERS_AND_RULES.md) for exact paths and exclusions):

- **Everyday & Business:** Slack, Teams, Zoom logs/recordings, Discord, Notion, Linear, OneDrive, Dropbox, DriveFS, Office caches, Mail attachments, Spotify, Stremio, VLC, crash reports, and old installers in `~/Downloads`.
- **Gaming:** Steam caches/shaders and large installed game sizes, Epic, Battle.net, Riot, Minecraft logs/assets, CrossOver/Whisky bottles, emulator shader caches, Unity, Unreal, and Godot. Saves, worlds, and ROMs are excluded.
- **UI/UX & Design:** Figma desktop/font cache, Sketch caches and autosaves, Adobe Creative Cloud media/disk caches, Affinity, Blender, Rive, Framer, Zeplin, font caches, and CleanShot/Shottr/OBS caches.
- **Mobile & iOS:** `xcrun simctl` runtimes (including duplicate `Cryptex` + `AssetsV2` detection), simulator device data, Xcode `DerivedData`, `DeviceSupport`, `Archives`, root-owned `dyld` cache, and CocoaPods.
- **Android & Flutter:** AVDs, NDKs (locks Flutter's default `ndkVersion`), orphan system images, old Android Studio versions, Gradle caches/wrappers (locks versions used by opted-in projects), `~/.pub-cache`, `~/.dartServer`, Expo, and KMP.
- **Web & Node:** npm, yarn, pnpm (`pnpm store prune`), Bun, Corepack, `node-gyp`, TypeScript, old nvm Node versions, Playwright/Puppeteer/Cypress/Chrome-headless, browser caches (no profiles or passwords), and stale project artifacts.
- **Backend & Docker:** Docker, Colima, OrbStack, Podman, Homebrew, Python (`pip`/`uv`/`poetry`/`conda`), Rust (`cargo` + stale `target/`), Go, Maven/sbt/Ruby/PHP/.NET, PostgreSQL/pgAdmin/Postman logs, and cloud CLI caches (never `~/.ssh` or credentials).
- **AI Tools & IDEs:** Codex, Antigravity, Claude Code and Desktop, Cursor, Windsurf, GitHub Copilot, Gemini CLI, Ollama, HuggingFace, LM Studio, Whisper, PyTorch, VS Code cached VSIXs, and Arduino15.
- **macOS System:** Time Machine local snapshots (`tmutil`), `/private/var/folders` clones, logs, MobileSync backups, Trash, and read-only visibility for Apple Intelligence/Siri assets.

## Themes & Safety Defaults

- **Appearance in Settings:** Defaults to **System**, with **Light**, **Dark (Slate)**, and **Dark (Pure Black)** options.
- **Guided sample walkthrough:** First launch includes a short interactive sample preview (never touching real files). Replay it anytime from **Settings -> Guided Walkthrough**.
- **Guided Full Disk Access setup:** Full Disk Access is optional and only needed for Mail, Safari, and MobileSync backups. Because macOS hides non-App Store apps from that list until added manually, Unbloat walks you through clicking `+` (or dragging `Unbloat.app` from Finder) and refreshes status automatically when you switch back.
- **Move to Trash by default:** Filesystem deletions go to macOS Trash unless you switch to Permanent Delete in Settings (empty Trash in Finder to reclaim APFS disk space). Official CLIs (`simctl`, `brew`, `pnpm`, `docker`) cannot use Trash and are clearly labeled.
- **Always asks first:** First-launch disclaimer acceptance and a mandatory confirmation dialog before every deletion.
- **Manual-only in-app updates:** Check for newer releases inside **Settings -> Updates** or **About Unbloat**. Zero background requests ever happen; downloaded DMGs are verified with SHA-256 before installing.
- **Copyable Terminal fallback:** Whenever admin rights, Full Disk Access, or SIP block direct deletion, Unbloat shows the exact shell command with a Copy button and dry-run preview.

## Verify offline scanning behavior

Unbloat is distributed outside the Mac App Store with App Sandbox disabled so it can inspect hidden developer folders. It omits the `com.apple.security.network.client` entitlement and makes zero background network requests (the only network call happens when you manually click **Check for Updates**). While the app is running and scanning, confirm zero active sockets in Terminal:

```bash
lsof -i -a -c Unbloat
```

Expected output: empty.

## Build from source

If you prefer compiling locally (no Gatekeeper popup at all):

```bash
git clone https://github.com/srinivasa-dev/unbloat.git
cd unbloat
flutter pub get
flutter test
flutter build macos --release
open build/macos/Build/Products/Release/Unbloat.app
```

## Documentation & Links

- Website: [unbloat.srinivasa.dev](https://unbloat.srinivasa.dev)
- Privacy Policy: [unbloat.srinivasa.dev/privacy.html](https://unbloat.srinivasa.dev/privacy.html) (offline copy in `assets/legal/privacy.md`)
- Terms & Conditions: [unbloat.srinivasa.dev/terms.html](https://unbloat.srinivasa.dev/terms.html) (offline copy in `assets/legal/terms.md`)
- Full docs: [docs/README.md](docs/README.md)
- Contributing & sync policy: [CONTRIBUTING.md](CONTRIBUTING.md) and [AGENTS.md](AGENTS.md)
- Security policy: [SECURITY.md](SECURITY.md)

## Disclaimer

**Use at your own risk.** The developer (Srinivasa Yadav) and contributors are not responsible or liable for any lost files, deleted saves, broken projects, or system issues resulting from using Unbloat or running any command shown in it. Keep backups (such as Time Machine). See [DISCLAIMER.md](DISCLAIMER.md) and the [Apache License, Version 2.0](LICENSE).

## License

Copyright 2026 [Srinivasa Yadav](https://srinivasa.dev). Licensed under the [Apache License, Version 2.0](LICENSE).
