# Contributing to Unbloat

Thanks for helping make macOS storage cleanup transparent and safe.

## Before You Start

Read [AGENTS.md](AGENTS.md) and [docs/ADDING_A_SCANNER.md](docs/ADDING_A_SCANNER.md). Every rule must follow three principles:

1. **100% offline** (no network calls or telemetry).
2. **Conservative safety rating** (when in doubt, use `SafetyLevel.checkFirst`, never `safe`).
3. **Never touch user work or credentials** (saves, ROMs, source files, DB `data/`, profiles, tokens, `~/.ssh`).

## Development Setup

```bash
git clone https://github.com/srinivasa-dev/unbloat.git
cd unbloat
flutter pub get
flutter test
flutter run -d macos
```

## Pull Request Checklist

- Add or update unit tests under `test/` (use temp directories and fixtures, never mutate real user paths).
- Run `flutter analyze`, `dart format --output=none --set-exit-if-changed lib test`, and `flutter test`.
- Keep documentation in sync: update `docs/SCANNERS_AND_RULES.md`, `README.md`, `site/`, `assets/legal/`, and `CHANGELOG.md` whenever behavior changes.
- Verify the release build compiles cleanly (`flutter build macos --release`).

## Licensing

By contributing, you agree that your contributions are licensed under the [Apache License, Version 2.0](LICENSE).
