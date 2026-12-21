# Security Policy

Unbloat is a local, 100% offline macOS utility that inspects and deletes files on user machines. Security and trust matter more than features.

## Threat Model & Guarantees

- **Offline-first & manual updates only:** Neither `DebugProfile.entitlements` nor `Release.entitlements` requests `com.apple.security.network.client`. Scanning and cleaning make zero network requests (`lsof -i -a -c Unbloat` stays empty). Only when a user explicitly clicks **Check for Updates**, the native Swift updater contacts allowlisted HTTPS GitHub hosts and verifies `SHA256SUMS.txt` with `CryptoKit.SHA256` before mounting or replacing the app bundle.
- **No root GUI:** The Flutter interface runs strictly as the normal logged-in user.
- **Allowlisted admin actions:** Elevated operations in `macos/Runner/MainFlutterWindow.swift` accept only known `commandId` values and validated canonical paths (rejecting SIP paths, traversal `..`, and arbitrary shell strings).
- **Safe fallbacks:** When elevation is canceled or denied by macOS (SIP/TCC), Unbloat never attempts workarounds; it shows the exact copyable Terminal command instead.
- **No credential scanning:** Unbloat never reads or deletes `~/.ssh`, keychains, browser cookies/passwords, `~/.aws/credentials`, `~/.kube/config`, or `~/.npmrc`.

## Supported Versions

Only the latest tagged release on `https://github.com/srinivasa-dev/unbloat/releases` receives security fixes.

## Reporting a Vulnerability

Please **do not** open a public GitHub issue for security bugs (such as path traversal, unintended file deletion, symlink escapes, or privilege escalation).

Instead:
- Use **GitHub Private Vulnerability Reporting** (`Security` tab -> `Report a vulnerability`) on `https://github.com/srinivasa-dev/unbloat`, **or**
- Contact the maintainer via `https://srinivasa.dev`.

Include the macOS version, Unbloat version, scanner or command involved, and minimal reproduction steps.
