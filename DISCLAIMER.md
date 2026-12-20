# Disclaimer & Liability Notice

**Last updated:** December 20, 2026  
**Product:** Unbloat (`dev.srinivasa.unbloat`)  
**Author:** Srinivasa Yadav (`https://srinivasa.dev`)  
**Repository:** `https://github.com/srinivasa-dev/unbloat`

## Use at Your Own Risk

Unbloat inspects and removes files, caches, logs, runtime images, and tool artifacts on your Mac based on your explicit selection and confirmation.

By downloading, building, opening, or using Unbloat (or running any Terminal command shown or copied from Unbloat), **you acknowledge and accept** that:

1. **You are solely responsible** for reviewing every item, path, and command before approving deletion or running it in Terminal.
2. **The developer (Srinivasa Yadav) and contributors are not responsible or liable** for any lost files, deleted saves or project data, corrupted installations, broken development environments, lost productivity, or any other direct or indirect damages resulting from the use of this software.
3. **No Warranty (AS IS):** Consistent with Sections 7 and 8 of the Apache License, Version 2.0, Unbloat is provided **"AS IS"**, without warranties or conditions of any kind, either express or implied.

## Safety Defaults Are Helpers, Not Guarantees

- Unbloat defaults to **Move to Trash** wherever macOS allows it so you can recover accidentally removed folders.
- Official CLI actions (such as `xcrun simctl runtime delete`, `brew cleanup`, `pnpm store prune`, or `docker system prune`) and **Permanent Delete** mode **cannot use the Trash** and may not be reversible.
- **Keep backups** (for example, Time Machine) of anything you cannot afford to lose.
- Items marked **Check First** are never auto-selected, and active-version checks only inspect project roots you explicitly allow.

## No Affiliation With Apple or Referenced Vendors

Unbloat is an independent open-source project and is not affiliated with, endorsed by, or sponsored by Apple Inc., Google LLC, Microsoft, Adobe, Figma, Valve/Steam, Epic Games, or any other software vendor whose cache paths appear in the scanner catalog.
