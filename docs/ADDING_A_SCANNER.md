# Adding a New Scanner Rule

1. Open the matching module in `lib/scanners/` (or create a new class implementing `Scanner`).
2. Emit `CleanupItem` entries with accurate `title`, `subtitle`, `paths`, `sizeBytes`, `safety`, `privilege`, `deleteCommand`, `dryRunCommand`, and `reason`.
3. Follow conservative defaults:
   - Purely rebuildable cache or log -> `SafetyLevel.safe`
   - Media, game installs, models, autosaves, old SDKs -> `SafetyLevel.checkFirst`
   - Active project/app version -> `SafetyLevel.protectedKeep`
   - System-managed read-only path -> `SafetyLevel.systemManaged`
4. Add fixture-based unit tests under `test/` (never modify real user directories).
5. Update `docs/SCANNERS_AND_RULES.md`, `README.md` (if category changes), and `CHANGELOG.md`.
6. Run:
   ```bash
   flutter analyze
   dart format --output=none --set-exit-if-changed lib test
   flutter test
   ```
