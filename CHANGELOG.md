# Changelog

All notable changes to **Unbloat** are documented here.  
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and [Semantic Versioning](https://semver.org/).

## [0.1.0] - 2026-12-20

### Added
- Initial open-source release under the Apache License 2.0 (`dev.srinivasa.unbloat`).
- 100% offline Flutter macOS desktop app with non-sandboxed entitlements and zero network access.
- **9 deep scanner modules** covering Everyday & Business, Gaming, UI/UX Design, Mobile & iOS (with duplicate `Cryptex` + `AssetsV2` runtime detection), Android (with Flutter NDK & Gradle wrapper protection), Web & Frontend, Backend/DevOps/Data, AI Tools & IDEs (Codex, Antigravity, Claude Code/Desktop, Cursor, Windsurf, Copilot, Gemini CLI, Ollama, HuggingFace, LM Studio), and macOS System Bloat.
- Native Swift bridge (`NativeBridge.swift`) for Move to Trash, Full Disk Access detection, Finder reveal, accurate macOS disk stats, and strictly allowlisted `osascript` admin prompts.
- Always-available copyable Terminal commands, dry-run previews, and `.sh` export in **Command Queue**.
- Mandatory first-launch disclaimer gate, per-delete confirmation dialog, and bundled offline legal docs (`assets/legal/`).
- Theme picker in **Settings**: **System** (default), **Light**, **Dark — Slate**, and **Dark — Pure Black (OLED)**.
- Default **Move to Trash** mode with optional **Permanent Delete** toggle in Settings.
- Local cleanup history log (`history.jsonl`) with real `df -k` delta accounting.
- Static landing & legal website in `site/` for `https://unbloat.srinivasa.dev`.
- Complete documentation suite in `docs/`, GitHub Actions CI & release workflows, issue/PR templates, and `AGENTS.md` sync policy.
