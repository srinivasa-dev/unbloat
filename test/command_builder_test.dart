import 'package:flutter_test/flutter_test.dart';
import 'package:unbloat/core/models/cleanup_item.dart';
import 'package:unbloat/core/services/command_builder.dart';

void main() {
  group('CommandBuilder', () {
    test('shell-escapes spaces and single quotes safely', () {
      expect(
        CommandBuilder.shellQuote("/Users/me/My App's Cache"),
        equals("'/Users/me/My App'\\''s Cache'"),
      );
    });

    test('blocks SIP-protected paths from rm -rf generation', () {
      expect(CommandBuilder.safeRemoveCommand(['/']), isNull);
      expect(
        CommandBuilder.safeRemoveCommand(['/System/Library/AssetsV2']),
        isNull,
      );
      expect(CommandBuilder.safeRemoveCommand(['/usr/bin']), isNull);
      expect(CommandBuilder.safeSudoRemoveCommand(['/System/Library']), isNull);
    });

    test('builds safe sudo remove command for allowlisted /Library cache', () {
      expect(
        CommandBuilder.safeSudoRemoveCommand([
          '/Library/Developer/CoreSimulator/Caches/dyld',
        ], contentsOnly: true),
        equals("sudo rm -rf '/Library/Developer/CoreSimulator/Caches/dyld'/*"),
      );
    });

    test(
      'generates dry-run du command and shell script header with disclaimer',
      () {
        const item = CleanupItem(
          id: 't1',
          category: CleanupCategory.web,
          title: 'npm Cache',
          subtitle: 'cache',
          paths: ['/tmp/fake_npm'],
          sizeBytes: 2048,
          safety: SafetyLevel.safe,
          privilege: PrivilegeLevel.user,
          reason: 'Rebuildable',
          deleteCommand: "rm -rf '/tmp/fake_npm'",
        );

        expect(
          CommandBuilder.dryRunCommand(item.paths),
          "du -sh '/tmp/fake_npm'",
        );
        final script = CommandBuilder.buildShellScript([item]);
        expect(script, contains('#!/usr/bin/env bash'));
        expect(script, contains('DISCLAIMER'));
        expect(script, contains('set -euo pipefail'));
        expect(script, contains("rm -rf '/tmp/fake_npm'"));
      },
    );
  });
}
