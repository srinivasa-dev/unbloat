# Security, Permissions & Offline Verification

## Why Unbloat Is Not Sandboxed

A sandboxed Mac App Store app cannot inspect `~/.gradle`, `~/.android`, `/Library/Developer`, Docker sockets, or AI tool caches. Unbloat disables `com.apple.security.app-sandbox` and omits `com.apple.security.network.client` entirely.

## Permission Tiers

1. **Standard user:** Covers most caches in `~/` and official CLIs (`xcrun simctl`, `brew`, `docker`, `pnpm`).
2. **Full Disk Access (optional):** Required by macOS TCC for `~/Library/Containers/com.apple.mail/...`, `MobileSync/Backup`, and Safari cache. If denied, Unbloat shows a status badge, opens System Settings on click, and provides a copyable Terminal command.
3. **Administrator (`osascript` allowlist):** Only runs strictly allowlisted operations (for example clearing `/Library/Developer/CoreSimulator/Caches/dyld/*` or `/Library/Caches/com.apple.ATS/*`) via macOS's native password prompt. Never runs the Flutter GUI as `root`.
4. **SIP / System-Managed:** Paths inside `/System/Library/AssetsV2` are never deleted with `rm -rf`. Unbloat invokes Apple's official `xcrun simctl runtime delete <UUID>` or displays them read-only.

## Verify Offline Behavior

Run this in Terminal while Unbloat is open:

```bash
lsof -i -a -c Unbloat
```

Expected output: empty (zero active TCP/UDP sockets).
