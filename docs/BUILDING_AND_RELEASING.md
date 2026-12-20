# Building & Releasing Unbloat

## Local Development Build

```bash
flutter pub get
flutter test
flutter run -d macos
```

## Release Build & DMG

```bash
flutter build macos --release
mkdir -p dist/dmg_root
cp -R build/macos/Build/Products/Release/Unbloat.app dist/dmg_root/
ln -s /Applications dist/dmg_root/Applications
hdiutil create -volname "Unbloat" -srcfolder dist/dmg_root -ov -format UDZO dist/Unbloat-v0.1.0-macOS.dmg
cd dist && shasum -a 256 Unbloat-v0.1.0-macOS.dmg > SHA256SUMS.txt
```

## Gatekeeper (Unsigned Open-Source Builds)

Until signed with an Apple Developer ID and notarized, macOS Gatekeeper warns on first launch for downloaded `.dmg` builds. Users can either **Right-click -> Open** (or **System Settings -> Privacy & Security -> Open Anyway**) or clear the quarantine attribute after verifying the SHA-256 checksum:

```bash
xattr -dr com.apple.quarantine /Applications/Unbloat.app
```

## Optional Future Code Signing & Notarization

When a Developer ID Application certificate is added to GitHub Actions secrets, sign with `--options runtime --entitlements macos/Runner/Release.entitlements`, submit via `xcrun notarytool submit --wait`, and staple with `xcrun stapler staple`.
