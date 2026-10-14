library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

import 'literal_allowlist.dart';
import 'token_guard.dart';

void main() {
  final root = Directory.current;
  final files = screenedFiles(root);
  final findings = scanScreenLiterals(root);
  final references = scanScreenTokenReferences(root);

  test(
    'the guard scans where user interface lives, and lib/app holds none',
    () {
      expect(
        files,
        contains('lib/presentation/ask/ask_screen.dart'),
        reason:
            'the guard is not looking at the screens (ran from ${root.path})',
      );

      expect(
        files,
        contains('lib/presentation/editor/note_editor_screen.dart'),
        reason: 'the guard is not looking at the shared note editor',
      );
      expect(files.length, greaterThanOrEqualTo(12));

      final defined = widgetClassesIn(root, 'lib/app');
      expect(
        defined,
        isEmpty,
        reason:
            'lib/app is wiring: the router names screens and builds none. Move '
            'this widget to lib/presentation/<feature>/ instead:\n'
            '${defined.join('\n')}',
      );

      expect(
        findings,
        isEmpty,
        reason:
            'a screen still hard-codes a colour, gap, radius or size; declare the '
            'step and consume it',
      );
    },
  );

  test('no screen introduces a literal colour, spacing, radius or size', () {
    final observed = <String, int>{};
    for (final finding in findings) {
      observed.update(finding.key, (count) => count + 1, ifAbsent: () => 1);
    }

    final undeclared = <String>[];
    for (final entry in observed.entries) {
      final allowed = allowedScreenLiterals[entry.key] ?? 0;
      if (entry.value > allowed) {
        undeclared.add("'${entry.key}': ${entry.value},");
      }
    }

    final remaining = allowedScreenLiterals.values.fold<int>(
      0,
      (sum, count) => sum + count,
    );
    expect(
      undeclared,
      isEmpty,
      reason:
          'Undeclared design values in screens. Declare the step and consume '
          'it, or record it in test/design/literal_allowlist.dart. To paste:\n'
          '${undeclared.join('\n')}\n'
          '$remaining allowlisted screen literals remain; the ledger must be '
          'empty by ticket 0018.',
    );
  });

  test('the allowlist is exact, so it can only shrink', () {
    final observed = <String, int>{};
    for (final finding in findings) {
      observed.update(finding.key, (count) => count + 1, ifAbsent: () => 1);
    }

    final stale = <String>[];
    for (final entry in allowedScreenLiterals.entries) {
      final found = observed[entry.key] ?? 0;
      if (found != entry.value) {
        stale.add('${entry.key}: recorded ${entry.value}, found $found');
      }
    }
    expect(
      stale,
      isEmpty,
      reason:
          'The ledger no longer matches the screens, so the burn-down has '
          'stalled. Delete or correct these entries:\n${stale.join('\n')}',
    );

    final remaining = allowedScreenLiterals.values.fold<int>(
      0,
      (sum, count) => sum + count,
    );
    // ignore: avoid_print
    print(
      'token guard: $remaining recorded screen literals remain '
      '(0 required by ticket 0018)',
    );
  });

  test('a screen only reaches for a declared scale step', () {
    final declared = <String, Set<String>>{
      'SynapseSpacing': {for (final step in SynapseSpacing.steps) step.name},
      'SynapseRadius': {for (final step in SynapseRadius.steps) step.name},
      'SynapseTypeScale': {
        for (final step in SynapseTypeScale.steps) step.name,
      },
      'SynapseSizing': {for (final step in SynapseSizing.steps) step.name},
    };

    final unknown = <String>[];
    for (final reference in references) {
      final steps = declared[reference.scale];
      if (steps == null || !steps.contains(reference.step)) {
        unknown.add(
          '${reference.file} uses ${reference.scale}.${reference.step}, which '
          'is not a declared step',
        );
      }
    }
    expect(unknown, isEmpty, reason: unknown.join('\n'));
  });

  test('the scanner bites: every kind of literal is a finding', () {
    final sandbox = Directory.systemTemp.createTempSync('synapse_token_guard');
    addTearDown(() => sandbox.deleteSync(recursive: true));
    final screens = Directory('${sandbox.path}/lib/presentation')
      ..createSync(recursive: true);

    // dart format off
    File('${screens.path}/fake_screen.dart').writeAsStringSync('''
const EdgeInsets.all(17),
const SizedBox(height: 33),
BorderRadius.circular(9),
Color(0xFF123456),
Icon(Icons.add, size: 19),
BackdropFilter(filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24)),
surface.withValues(alpha: 0.62),
borderWidth: 1,
''');
    // dart format on

    final found = scanScreenLiterals(
      sandbox,
      paths: ['lib/presentation'],
    ).map((finding) => finding.key).toList()..sort();

    expect(found, [
      'lib/presentation/fake_screen.dart|colour|Color(0xFF123456)',

      'lib/presentation/fake_screen.dart|opacity|0.62',
      'lib/presentation/fake_screen.dart|opacity|alpha: 0.62',
      'lib/presentation/fake_screen.dart|radius|BorderRadius.circular(9)',
      'lib/presentation/fake_screen.dart|sizing|borderWidth: 1',
      'lib/presentation/fake_screen.dart|sizing|sigmaX: 24',
      'lib/presentation/fake_screen.dart|sizing|sigmaY: 24',
      'lib/presentation/fake_screen.dart|sizing|size: 19',
      'lib/presentation/fake_screen.dart|spacing|EdgeInsets.all(17)',
      'lib/presentation/fake_screen.dart|spacing|height: 33',
    ]);
  });
}
