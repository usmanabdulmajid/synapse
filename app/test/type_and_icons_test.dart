library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

const Map<String, String> allowedFontFamilyFiles = {
  'lib/design/synapse_theme.dart':
      'the theme, which is where the family is set',
  'lib/design/components/markdown_view.dart':
      'a code span, which asks for monospace on purpose',
};

List<String> _libraryFiles() {
  final root = Directory.current;
  final files = <String>[];
  for (final entity in Directory(
    '${root.path}/lib',
  ).listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    files.add(entity.path.substring(root.path.length + 1));
  }
  files.sort();
  return files;
}

bool _isComment(String line) {
  final trimmed = line.trimLeft();
  return trimmed.startsWith('//') || trimmed.startsWith('*');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the guard is looking at the app, not at an empty tree', () {
    final files = _libraryFiles();
    expect(files, contains('lib/design/synapse_theme.dart'));
    expect(files, contains('lib/presentation/editor/note_editor_screen.dart'));
    expect(files.length, greaterThanOrEqualTo(50));
  });

  test('the family is the theme\'s, in both modes', () {
    expect(SynapseTheme.light.textTheme.bodyMedium?.fontFamily, 'Manrope');
    expect(SynapseTheme.dark.textTheme.bodyMedium?.fontFamily, 'Manrope');
    expect(synapseTextFamily, 'Manrope');
  });

  test('no file names a font family outside the theme and the code span', () {
    final named = RegExp('''fontFamily:\\s*['"]([^'"]*)['"]''');
    final found = <String, Set<String>>{};
    for (final file in _libraryFiles()) {
      for (final line in File(file).readAsLinesSync()) {
        for (final match in named.allMatches(line)) {
          found.putIfAbsent(match.group(1)!, () => <String>{}).add(file);
        }
      }
    }

    expect(
      found.keys,
      ['monospace'],
      reason:
          'the only family a file may name in quotes is the code span\'s '
          'monospace; the app\'s own family is named once, in the theme',
    );
    expect(found['monospace'], {
      'lib/design/components/markdown_view.dart',
    }, reason: 'monospace is the code span\'s exception and nothing else\'s');
  });

  test('a mention of a font family is where the allowlist says it is', () {
    final mentioning = <String>{};
    for (final file in _libraryFiles()) {
      for (final line in File(file).readAsLinesSync()) {
        if (line.contains('fontFamily')) mentioning.add(file);
      }
    }
    expect(
      mentioning.difference(allowedFontFamilyFiles.keys.toSet()),
      isEmpty,
      reason:
          'a file outside ${allowedFontFamilyFiles.keys.join(', ')} reads or '
          'sets a font family; take it from the theme instead',
    );
  });

  test('nothing in lib/ uses a Material icon family', () {
    final materialIcon = RegExp(r'(^|[^A-Za-z_])Icons\.[a-z_]');
    final found = <String>[];
    for (final file in _libraryFiles()) {
      final lines = File(file).readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (_isComment(lines[i])) continue;
        if (materialIcon.hasMatch(lines[i])) {
          found.add('$file:${i + 1}|${lines[i].trim()}');
        }
      }
    }
    expect(
      found,
      isEmpty,
      reason:
          'a Material glyph is used in the app. The app\'s glyphs are Lucide — '
          'a filled Material shape among line drawings is the inconsistency '
          'ticket 0034 removed, and one reintroduced here would pass every '
          'widget test while being the only non-Lucide glyph on the screen:'
          '\n${found.join('\n')}',
    );
  });

  test('the golden harness can load every family the app bundles', () async {
    final manifest = json.decode(
      await rootBundle.loadString('FontManifest.json'),
    ) as List<dynamic>;
    final families = <String, List<dynamic>>{
      for (final entry in manifest.cast<Map<String, dynamic>>())
        entry['family'] as String: entry['fonts'] as List<dynamic>,
    };

    expect(
      families.keys,
      containsAll(<String>['Manrope', 'packages/flutter_lucide/lucide']),
      reason: 'the build does not carry the type and the glyphs it draws',
    );

    final weights = <int?>[
      for (final font in families['Manrope']!.cast<Map<String, dynamic>>())
        font['weight'] as int?,
    ];
    expect(
      weights,
      containsAll(<int?>[null, 500, 600, 700]),
      reason:
          'Manrope is bundled at regular 400, medium 500, semi-bold 600 and '
          'bold 700, one entry per weight; a missing one is a weight the '
          'engine synthesises instead of drawing',
    );
  });
}
