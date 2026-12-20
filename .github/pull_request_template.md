## Summary

<!-- Describe what changed and why. -->

## Checklist

- [ ] App stays **100% offline** (no network entitlements, HTTP clients, or telemetry).
- [ ] No credentials, browser profiles, game saves, ROMs, chat DBs, synced documents, or source files are targeted.
- [ ] New/changed scanner rules have conservative safety ratings (`safe` vs `checkFirst`).
- [ ] Unit/widget tests added or updated and passing (`flutter test`).
- [ ] `flutter analyze` and `dart format --output=none --set-exit-if-changed lib test` pass.
- [ ] Matching docs updated in the same PR per [AGENTS.md](AGENTS.md):
  - [ ] `docs/SCANNERS_AND_RULES.md`
  - [ ] `docs/SECURITY_AND_PERMISSIONS.md` / `SECURITY.md`
  - [ ] `README.md` / `site/` / `assets/legal/` / `CHANGELOG.md`
