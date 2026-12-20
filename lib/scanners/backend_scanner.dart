import 'dart:io';

import 'package:path/path.dart' as p;

import '../core/models/cleanup_item.dart';
import 'scanner.dart';

class BackendScanner extends BaseScanner {
  @override
  CleanupCategory get category => CleanupCategory.backend;

  @override
  Future<List<CleanupItem>> scan(ScanContext ctx) async {
    final items = <CleanupItem>[];
    final specs = <Future<CleanupItem?>>[
      ctx.pathRule(
        id: 'backend_docker',
        category: category,
        title: 'Docker Desktop Images & Build Cache',
        subtitle: 'Docker.raw disk image (pruned safely via Docker CLI)',
        paths: const [
          '~/Library/Containers/com.docker.docker/Data/vms/0/data/Docker.raw',
        ],
        safety: SafetyLevel.checkFirst,
        privilege: PrivilegeLevel.officialCli,
        cliExecutable: 'docker',
        cliArgs: const ['system', 'prune', '-af'],
        deleteCommand: 'docker system prune -af',
        dryRunCommand: 'docker system df',
        reason: 'Removes stopped containers, unused networks, and dangling/unused images. Volumes are kept unless you add --volumes.',
        tags: const ['Docker'],
      ),
      ctx.pathRule(
        id: 'backend_colima_orbstack',
        category: category,
        title: 'Colima, OrbStack & Podman VM Data',
        subtitle: 'Container VM disks and caches (review before removing)',
        paths: const [
          '~/.colima',
          '~/.orbstack',
          '~/.local/share/containers',
          '~/Library/Application Support/rancher-desktop',
        ],
        safety: SafetyLevel.checkFirst,
        reason:
            'VM disks may contain local databases or images you still need.',
        tags: const ['Containers'],
      ),
      ctx.pathRule(
        id: 'backend_homebrew',
        category: category,
        title: 'Homebrew Download Cache',
        subtitle: 'Cached bottles, casks & old portable-ruby versions',
        paths: const ['~/Library/Caches/Homebrew'],
        safety: SafetyLevel.safe,
        privilege: PrivilegeLevel.officialCli,
        cliExecutable: 'brew',
        cliArgs: const ['cleanup', '--prune=all', '-s'],
        deleteCommand: 'brew cleanup --prune=all -s',
        dryRunCommand: 'brew cleanup --prune=all -n',
        reason: 'Official Homebrew cleanup command.',
        tags: const ['Homebrew'],
      ),
      ctx.pathRule(
        id: 'backend_python_cache',
        category: category,
        title: 'Python Tool Caches',
        subtitle: 'pip, uv, poetry, mypy, ruff & conda package caches',
        paths: const [
          '~/Library/Caches/pip',
          '~/Library/Caches/com.apple.python',
          '~/.cache/uv',
          '~/.cache/poetry',
          '~/.cache/pypoetry/cache',
          '~/.cache/mypy',
          '~/.cache/ruff',
          '~/.conda/pkgs',
        ],
        safety: SafetyLevel.safe,
        reason: 'Leaves active virtualenvs untouched.',
        tags: const ['Python'],
      ),
      ctx.pathRule(
        id: 'backend_rust_cache',
        category: category,
        title: 'Rust Cargo & Rustup Caches',
        subtitle: '~/.cargo/registry/cache, git/db & rustup downloads',
        paths: const [
          '~/.cargo/registry/cache',
          '~/.cargo/registry/src',
          '~/.cargo/git/db',
          '~/.rustup/downloads',
        ],
        safety: SafetyLevel.safe,
        reason:
            'Toolchains remain installed; Cargo re-downloads crates on build.',
        tags: const ['Rust'],
      ),
      ctx.pathRule(
        id: 'backend_go_cache',
        category: category,
        title: 'Go Build & Module Cache',
        subtitle: 'go-build cache & module download cache',
        paths: const [
          '~/Library/Caches/go-build',
          '~/go/pkg/mod/cache/download',
        ],
        safety: SafetyLevel.safe,
        privilege: PrivilegeLevel.officialCli,
        cliExecutable: 'go',
        cliArgs: const ['clean', '-cache'],
        deleteCommand: 'go clean -cache',
        reason: 'Safe rebuildable Go compiler cache.',
        tags: const ['Go'],
      ),
      ctx.pathRule(
        id: 'backend_jvm_misc_cache',
        category: category,
        title: 'Maven, sbt, Ruby, PHP & .NET Caches',
        subtitle: '~/.m2, ~/.ivy2, ~/.sbt, ~/.gem, ~/.composer & NuGet caches',
        paths: const [
          '~/.m2/repository',
          '~/.ivy2/cache',
          '~/.sbt/boot',
          '~/.cache/coursier',
          '~/.gem/cache',
          '~/.composer/cache',
          '~/.nuget/packages',
          '~/.local/share/NuGet/http-cache',
        ],
        safety: SafetyLevel.safe,
        reason: 'Dependency caches only; re-downloaded on next build.',
        tags: const ['JVM', 'Packages'],
      ),
      ctx.pathRule(
        id: 'backend_cloud_cli_cache',
        category: category,
        title: 'Cloud & IaC CLI Caches',
        subtitle: 'Terraform, kubectl, AWS, gcloud & Helm caches (credentials untouched)',
        paths: const [
          '~/.terraform.d/plugin-cache',
          '~/.kube/cache',
          '~/.aws/cli/cache',
          '~/.cache/gcloud',
          '~/.local/share/helm/repository',
        ],
        safety: SafetyLevel.safe,
        reason: 'Never touches ~/.ssh, ~/.aws/credentials, or ~/.kube/config.',
        tags: const ['Cloud', 'DevOps'],
      ),
      ctx.pathRule(
        id: 'backend_db_api_logs',
        category: category,
        title: 'pgAdmin & Postman Caches / Logs',
        subtitle: 'Caches and logs only (DB tables & collections untouched)',
        paths: const [
          '~/Library/Caches/com.postmanlabs.mac',
          '~/Library/Application Support/Postman/logs',
          '~/Library/Application Support/pgAdmin 4/logs',
        ],
        safety: SafetyLevel.safe,
        reason:
            'Leaves all saved Postman collections and database data untouched.',
        tags: const ['DB', 'API'],
      ),
    ];

    for (final item in await Future.wait(specs)) {
      if (item != null) items.add(item);
    }

    // Root-owned PostgreSQL logs (if present)
    for (final entry in await ctx.disk.safeListDir('/Library/PostgreSQL')) {
      if (entry is! Directory) continue;
      final logDir = p.join(entry.path, 'data/log');
      if (!await ctx.disk.exists(logDir)) continue;
      final size = await ctx.disk.getSizeBytes(logDir);
      if (size < 5 * 1024 * 1024) continue;
      items.add(
        CleanupItem(
          id: 'backend_pg_log_${p.basename(entry.path)}',
          category: category,
          title: 'PostgreSQL ${p.basename(entry.path)} Server Logs',
          subtitle: 'Logs only inside $logDir (data tables untouched)',
          paths: [logDir],
          sizeBytes: size,
          safety: SafetyLevel.safe,
          privilege: PrivilegeLevel.admin,
          adminCommandId: 'clear_postgresql_logs',
          deleteCommand: "sudo rm -rf '$logDir'/*",
          reason: 'Clears rotated PostgreSQL log files without touching database tables.',
          tags: const ['PostgreSQL', 'Admin'],
        ),
      );
    }

    // Stale Rust target/ and Python .venv inside opted-in project roots
    final cutoff = DateTime.now().subtract(
      Duration(days: ctx.staleDaysThreshold),
    );
    for (final root in ctx.projectRoots) {
      for (final project in await ctx.disk.safeListDir(root)) {
        if (project is! Directory) continue;
        final projName = p.basename(project.path);
        for (final entry in const [
          (
            'target',
            SafetyLevel.safe,
            'Rust Cargo build artifacts; rebuilt on cargo build.',
          ),
          (
            '.venv',
            SafetyLevel.checkFirst,
            'Python virtual environment; recreate before running.',
          ),
        ]) {
          final target = p.join(project.path, entry.$1);
          if (!await ctx.disk.exists(target)) continue;
          final mod = await ctx.disk.getLastModified(target);
          if (mod != null && mod.isAfter(cutoff)) continue;
          final size = await ctx.disk.getSizeBytes(target);
          if (size < 20 * 1024 * 1024) continue;
          items.add(
            CleanupItem(
              id: 'backend_proj_${projName}_${entry.$1}',
              category: category,
              title: '$projName / ${entry.$1}',
              subtitle:
                  'Untouched >${ctx.staleDaysThreshold} days inside opted-in project root',
              paths: [target],
              sizeBytes: size,
              safety: entry.$2,
              privilege: PrivilegeLevel.user,
              lastUsedAt: mod,
              reason: entry.$3,
              tags: const ['Stale Project'],
            ),
          );
        }
      }
    }

    return items;
  }
}
