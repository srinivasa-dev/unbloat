import '../core/models/cleanup_item.dart';
import 'scanner.dart';

/// Covers AI coding agents, CLI tools, local LLMs, and modern IDEs:
/// Codex, Antigravity, Claude Code/Desktop, Cursor, Windsurf, Copilot,
/// Gemini CLI, Ollama, HuggingFace, LM Studio, Whisper, PyTorch, VS Code, JetBrains.
class AiIdeScanner extends BaseScanner {
  @override
  CleanupCategory get category => CleanupCategory.aiIde;

  @override
  Future<List<CleanupItem>> scan(ScanContext ctx) async {
    final items = <CleanupItem>[];
    final specs = <Future<CleanupItem?>>[
      // Codex
      ctx.pathRule(
        id: 'ai_codex_cache',
        category: category,
        title: 'OpenAI Codex Runtimes & Cache',
        subtitle: '~/.cache/codex-runtimes & ~/Library/Caches/Codex',
        paths: const ['~/.cache/codex-runtimes', '~/Library/Caches/Codex'],
        safety: SafetyLevel.safe,
        reason: 'Rebuildable Codex CLI/app caches and runtime bundles.',
        tags: const ['Codex', 'AI'],
      ),

      // Antigravity & Gemini CLI
      ctx.pathRule(
        id: 'ai_antigravity_recordings',
        category: category,
        title: 'Antigravity Backups & Browser Recordings',
        subtitle:
            'Old backup & recorded browser videos (conversations/brain kept)',
        paths: const [
          '~/.gemini/antigravity-backup',
          '~/.gemini/antigravity-ide/browser_recordings',
          '~/.gemini/antigravity/browser_recordings',
          '~/.gemini/tmp',
        ],
        safety: SafetyLevel.safe,
        reason: 'Never deletes active ~/.gemini/antigravity/conversations or brain artifacts.',
        tags: const ['Antigravity', 'Gemini CLI'],
      ),
      ctx.pathRule(
        id: 'ai_antigravity_app_cache',
        category: category,
        title: 'Antigravity App & Updater Cache',
        subtitle: 'Caches and downloaded updater installers',
        paths: const [
          '~/Library/Caches/com.google.antigravity',
          '~/Library/Caches/antigravity-updater',
        ],
        safety: SafetyLevel.safe,
        reason:
            'Safe app caches; quit Antigravity first if clearing active cache.',
        tags: const ['Antigravity'],
      ),

      // Claude Code & Claude Desktop
      ctx.pathRule(
        id: 'ai_claude_desktop_cache',
        category: category,
        title: 'Claude Desktop Cache & Logs',
        subtitle: 'Electron caches and logs (auth & chats untouched)',
        paths: const [
          '~/Library/Caches/com.anthropic.claudefordesktop',
          '~/Library/Caches/com.anthropic.claudefordesktop.ShipIt',
          '~/Library/Application Support/Claude/Cache',
          '~/Library/Application Support/Claude/Code Cache',
          '~/Library/Application Support/Claude/GPUCache',
          '~/Library/Application Support/Claude/logs',
        ],
        safety: SafetyLevel.safe,
        reason: 'Never removes Claude config or MCP settings.',
        tags: const ['Claude', 'AI'],
      ),
      ctx.pathRule(
        id: 'ai_claude_cli_cache',
        category: category,
        title: 'Claude Code CLI Caches & Snapshots',
        subtitle: '~/.claude/{cache,logs,shell-snapshots} & ~/.cache/claude*',
        paths: const [
          '~/.claude/cache',
          '~/.claude/logs',
          '~/.claude/shell-snapshots',
          '~/.cache/claude',
          '~/.cache/claude-cli-nodejs',
        ],
        safety: SafetyLevel.safe,
        reason: 'Leaves ~/.claude/settings.json, credentials, and memory untouched.',
        tags: const ['Claude Code', 'CLI'],
      ),

      // Cursor, Windsurf, Copilot, Aider / OpenCode
      ctx.pathRule(
        id: 'ai_cursor_windsurf_cache',
        category: category,
        title: 'Cursor & Windsurf Caches',
        subtitle: 'Electron caches, CachedData & downloaded VSIX installers',
        paths: const [
          '~/Library/Application Support/Cursor/Cache',
          '~/Library/Application Support/Cursor/CachedData',
          '~/Library/Application Support/Cursor/CachedExtensionVSIXs',
          '~/Library/Application Support/Windsurf/Cache',
          '~/Library/Application Support/Windsurf/CachedData',
          '~/Library/Application Support/Windsurf/CachedExtensionVSIXs',
          '~/.codeium/cache',
        ],
        safety: SafetyLevel.safe,
        reason: 'Keeps installed extensions, keybindings, and settings intact.',
        tags: const ['Cursor', 'Windsurf'],
      ),
      ctx.pathRule(
        id: 'ai_copilot_cli_caches',
        category: category,
        title: 'GitHub Copilot & AI CLI Caches',
        subtitle: 'Copilot, Aider, OpenCode & Continue caches',
        paths: const [
          '~/.cache/github-copilot',
          '~/.aider/caches',
          '~/.cache/opencode',
          '~/.continue/index',
        ],
        safety: SafetyLevel.safe,
        reason: 'Index/cache data rebuilds on next session.',
        tags: const ['Copilot', 'CLI'],
      ),

      // Local LLM models (Check First — never auto-selected!)
      ctx.pathRule(
        id: 'ai_ollama_models',
        category: category,
        title: 'Ollama Local Models',
        subtitle: 'Downloaded model weights in ~/.ollama/models',
        paths: const ['~/.ollama/models'],
        safety: SafetyLevel.checkFirst,
        deleteCommand: 'ollama list  # then run: ollama rm <model>',
        reason:
            'Large multi-GB model files. Review individually before removing.',
        tags: const ['Ollama', 'LLM'],
      ),
      ctx.pathRule(
        id: 'ai_hf_lmstudio_models',
        category: category,
        title: 'HuggingFace, LM Studio, Whisper & PyTorch Caches',
        subtitle: 'Local ML weights and checkpoints',
        paths: const [
          '~/.cache/huggingface/hub',
          '~/.lmstudio/models',
          '~/.cache/whisper',
          '~/.cache/torch',
        ],
        safety: SafetyLevel.checkFirst,
        reason:
            'Large local ML downloads; verify you no longer need them offline.',
        tags: const ['LLM', 'ML'],
      ),

      // VS Code & general dev apps
      ctx.pathRule(
        id: 'ide_vscode_cache',
        category: category,
        title: 'VS Code Caches & Old VSIXs',
        subtitle: 'CachedExtensionVSIXs, Cache & CachedData (settings kept)',
        paths: const [
          '~/Library/Application Support/Code/CachedExtensionVSIXs',
          '~/Library/Application Support/Code/Cache',
          '~/Library/Application Support/Code/CachedData',
        ],
        safety: SafetyLevel.safe,
        reason: 'Installed extensions and user settings remain intact.',
        tags: const ['VS Code'],
      ),
      ctx.pathRule(
        id: 'ide_google_updater_arduino',
        category: category,
        title: 'GoogleUpdater & Arduino15 Caches',
        subtitle: 'Updater crx_cache & Arduino toolchains',
        paths: const [
          '~/Library/Application Support/Google/GoogleUpdater/crx_cache',
          '~/Library/Arduino15',
        ],
        safety: SafetyLevel.checkFirst,
        reason:
            'GoogleUpdater cache is safe; keep Arduino15 if you flash boards.',
        tags: const ['Tools'],
      ),
    ];

    for (final item in await Future.wait(specs)) {
      if (item != null) items.add(item);
    }
    return items;
  }
}
