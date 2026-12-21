# AGENTS.md — Repository & Documentation Sync Rules

These rules apply to **every human contributor and AI coding agent** working in `srinivasa-dev/unbloat`.

## Non-Negotiable Core Guarantees

1. **Offline-First Scanning (Manual Update Check Only):** Never add analytics SDKs, telemetry, or automatic background network requests. The sole allowed network action is the manual, user-initiated GitHub update check (`Settings -> Updates` / `About Unbloat`), strictly restricted to GitHub HTTPS hosts with mandatory SHA-256 verification before installing.
2. **No Root GUI:** Never run the Flutter app as `root`. Only strictly allowlisted privileged operations may go through `MainFlutterWindow.swift`.
3. **Mandatory Disclaimers & Confirmations:** Never bypass the first-launch disclaimer gate or the per-delete confirmation dialog.
4. **Move to Trash Default:** Keep `DeletionMode.trash` as the default for filesystem deletions; clearly label CLI actions that cannot use Trash.
5. **Conservative Exclusions:** Never target user credentials (`~/.ssh`, `~/.aws/credentials`, `~/.kube/config`, `~/.npmrc`), browser profiles/bookmarks/passwords, game saves/ROMs, chat databases, synced cloud documents, database `data/` tables, or `.psd`/`.ai`/`.xd`/`.fig`/`.sketch` source files.

## Mandatory Documentation Sync Policy

Whenever you change behavior, **update all matching docs in the same PR**:

| Change Type | Files That Must Be Updated Together |
|---|---|
| Add/edit/remove a scanner rule, path, or safety rating | `lib/scanners/*.dart`, `test/*`, `docs/SCANNERS_AND_RULES.md`, `README.md` (if category/audience changes), `site/index.html` (if highlighted) |
| Change permissions, entitlements, or admin commands | `macos/Runner/*.entitlements`, `macos/Runner/MainFlutterWindow.swift`, `docs/SECURITY_AND_PERMISSIONS.md`, `SECURITY.md`, `site/privacy.html`, `assets/legal/privacy.md` |
| Change disclaimer, privacy, or terms wording | `DISCLAIMER.md`, `assets/legal/*.md`, `site/{privacy,terms,disclaimer}.html`, and bump `AppConstants.disclaimerVersion` when users must re-accept |
| Change version, author, URLs, or bundle metadata | `pubspec.yaml`, `lib/core/app_constants.dart`, `macos/Runner/Configs/AppInfo.xcconfig`, `macos/Runner/Credits.rtf`, `CHANGELOG.md`, `README.md`, `site/index.html` |
| Change theme colors or appearance modes | `lib/theme/unbloat_theme.dart`, `site/styles.css`, `docs/ARCHITECTURE.md` |

## Writing Voice & Style

Keep docs, README, and website copy plain, direct, honest, and easy to scan. Avoid hype buzzwords and em-dashes in prose.

## Required Checks Before Merging

```bash
flutter analyze
dart format --output=none --set-exit-if-changed lib test
flutter test
flutter build macos --release
```
