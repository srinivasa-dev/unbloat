# Frequently Asked Questions

## Is Unbloat offline?
Yes, scanning and cleaning are 100% offline with zero telemetry and zero background network requests. Confirm anytime with `lsof -i -a -c Unbloat`. The only network request happens when you manually click **Check for Updates** in **Settings -> Updates** or **About Unbloat**, which checks GitHub Releases and verifies the downloaded `.dmg` with SHA-256 before installing.

## Do I need to re-enable Full Disk Access after updating?
Because open-source GitHub builds are unsigned until a Developer ID certificate is added, macOS sees each updated binary as a new hash and may ask you to toggle **Full Disk Access** back on once after updating.

## Why does macOS warn that the developer cannot be verified?
Open-source GitHub releases are unsigned until a paid Apple Developer ID certificate (\$99/yr) is added. Click **Done** (not Move to Bin), verify the `SHA256SUMS.txt` hash, then open **System Settings -> Privacy & Security -> Open Anyway** (or run `xattr -dr com.apple.quarantine /Applications/Unbloat.app`). Building locally from source avoids Gatekeeper completely.

## Why is Unbloat not listed under Full Disk Access?
macOS does not automatically add non-App Store or unsigned apps to **System Settings -> Privacy & Security -> Full Disk Access**. Open **Set Up Full Disk Access** inside Unbloat (from **Overview** or **Settings**), click **Open Full Disk Access**, then click **`+`** at the bottom of the list (or use **Reveal Unbloat.app in Finder** and drag it in) and toggle **Unbloat** on. When you switch back to Unbloat, the badge updates automatically. Full Disk Access is optional and only needed for Mail, Safari, and MobileSync backups.

## Can I recover something deleted by Unbloat?
By default, filesystem items are moved to **macOS Trash** so you can drag them back. Because Trash stays on the same APFS volume until emptied, free disk space updates only after you empty Trash in Finder. Official CLI actions (`xcrun simctl`, `brew`, `pnpm`, `docker`) and **Permanent Delete** mode bypass Trash and cannot be undone.

## Can I replay the first-launch walkthrough?
Yes. Open **Settings -> Guided Walkthrough** and click **Replay Walkthrough**. It uses static sample items and never changes files on your Mac.

## Why does Unbloat refuse to `rm -rf` `/System/Library/AssetsV2`?
That directory is protected by macOS System Integrity Protection (SIP). Unbloat runs Apple's official `xcrun simctl runtime delete <UUID>` command instead, which cleanly removes both Cryptex bundles and duplicate AssetsV2 copies.

## How do I uninstall Unbloat?
Drag `Unbloat.app` to Trash and optionally delete `~/Library/Application Support/Unbloat/`.
