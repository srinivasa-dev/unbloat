# Why Is macOS System Data Always So High?

Open **System Settings -> General -> Storage** and you will often see **60 GB to 150+ GB** sitting under one grey label called **System Data**. Finder does not break it down or offer a delete button because macOS buckets almost everything outside standard Documents/Apps/Photos/Developer summaries into that single bar.

## Where It Actually Hides

1. **Duplicate iOS Simulator Runtimes:** Older iOS simulator images in `/Library/Developer/CoreSimulator/Cryptex/Images/bundle/` can coexist alongside separate unmounted DMG copies in `/System/Library/AssetsV2/com_apple_MobileAsset_iOSSimulatorRuntime/` (we saw 3 iOS 18.x versions duplicated for **~25 GB extra** on one Mac).
2. **Developer & Build Caches:** `~/.gradle/caches` and old `wrapper/dists`, `~/.npm`, `~/.pnpm-store`, `~/.cargo`, `~/.pub-cache`, Xcode `iOS DeviceSupport` and `DerivedData`, `Docker.raw`, and old Android NDKs/AVDs.
3. **AI Coding Agents & Local Models:** Codex runtimes, Antigravity backups and browser recordings, Claude Code/Desktop caches, Cursor/Windsurf caches, Ollama/HuggingFace/LM Studio model weights.
4. **UI/UX & Creative Media Caches:** Figma desktop/font cache, Adobe `Media Cache Files` / After Effects `Disk Cache`, Sketch caches, Blender renders, font caches.
5. **Gaming & Everyday Apps:** Steam shaders and old game installs, Epic/Battle.net/Riot caches, Slack/Teams/Zoom/Discord/Spotify caches, `Chrome-headless`, Stremio cache, old `.dmg` installers in `~/Downloads`, and orphaned folders from uninstalled apps.
6. **macOS Snapshots & Temp Folders:** Time Machine local snapshots and `/private/var/folders/*/X` clones (like `Chrome.code_sign_clone`).

## Why Generic Advice Fails

Running `rm -rf` blindly risks wiping active Gradle wrappers, Flutter's default NDK, SSH keys, browser logins, game saves, or SIP-protected Apple paths. **Unbloat** inspects those paths read-only, cross-checks your active projects and installed app versions, defaults to **Move to Trash**, and falls back to official CLIs (`xcrun simctl`, `brew`, `docker`) or copyable Terminal commands whenever macOS restricts direct deletion.
