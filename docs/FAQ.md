# Frequently Asked Questions

## Is Unbloat really 100% offline?
Yes. It omits `com.apple.security.network.client` and includes no HTTP client, analytics, or update checker. Confirm anytime with `lsof -i -a -c Unbloat`.

## Why does macOS warn that the developer cannot be verified?
Open-source GitHub releases are unsigned until a Developer ID certificate is added. Verify the `SHA256SUMS.txt` hash, then Right-click -> Open or run `xattr -dr com.apple.quarantine /Applications/Unbloat.app`.

## Can I recover something deleted by Unbloat?
By default, filesystem items are moved to **macOS Trash** so you can drag them back. Official CLI actions (`xcrun simctl`, `brew`, `pnpm`, `docker`) and **Permanent Delete** mode bypass Trash and cannot be undone.

## Why does Unbloat refuse to `rm -rf` `/System/Library/AssetsV2`?
That directory is protected by macOS System Integrity Protection (SIP). Unbloat runs Apple's official `xcrun simctl runtime delete <UUID>` command instead, which cleanly removes both Cryptex bundles and duplicate AssetsV2 copies.

## How do I uninstall Unbloat?
Drag `Unbloat.app` to Trash and optionally delete `~/Library/Application Support/Unbloat/`.
