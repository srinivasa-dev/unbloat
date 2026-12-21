# Security, Permissions & Offline Verification

## Why Unbloat Is Not Sandboxed

A sandboxed Mac App Store app cannot inspect `~/.gradle`, `~/.android`, `/Library/Developer`, Docker sockets, or AI tool caches. Unbloat disables `com.apple.security.app-sandbox` and omits `com.apple.security.network.client` entirely.

## Permission Tiers

1. **Standard user:** Covers most caches in `~/` and official CLIs (`xcrun simctl`, `brew`, `docker`, `pnpm`).
2. **Full Disk Access (optional):** Required by macOS TCC for `~/Library/Containers/com.apple.mail/...`, `MobileSync/Backup`, and Safari cache. Because macOS never auto-adds non-App Store apps to the Full Disk Access list, Unbloat includes a guided setup dialog with **Open Full Disk Access** (using the modern `PrivacySecurity.extension?Privacy_AllFiles` URL with legacy fallback), **Reveal Unbloat.app in Finder** (for drag-and-drop), **Copy Path**, real read-probe detection, and automatic status refresh when returning to the app. If denied, Unbloat provides a copyable Terminal command instead.
3. **Administrator (`osascript` allowlist):** Only runs strictly allowlisted operations (for example clearing `/Library/Developer/CoreSimulator/Caches/dyld/*` or `/Library/Caches/com.apple.ATS/*`) via macOS's native password prompt. Never runs the Flutter GUI as `root`.
4. **SIP / System-Managed:** Paths inside `/System/Library/AssetsV2` are never deleted with `rm -rf`. Unbloat invokes Apple's official `xcrun simctl runtime delete <UUID>` or displays them read-only.

## Verify Offline Behavior

Run this in Terminal while Unbloat is open and scanning:

```bash
lsof -i -a -c Unbloat
```

Expected output: empty (zero active TCP/UDP sockets). Unbloat never runs background update checks or telemetry.

## Manual-Only In-App Updater

Only when you explicitly click **Check for Updates** in **Settings -> Updates** or **About Unbloat**, Unbloat fetches release metadata from allowlisted HTTPS GitHub hosts (`raw.githubusercontent.com`, `api.github.com`, `github.com`). If you click **Download & Install**, the downloaded `.dmg` is verified against `SHA256SUMS.txt` using `CryptoKit.SHA256` before mounting or replacing `Unbloat.app`. Any mismatch deletes the temp file immediately.
