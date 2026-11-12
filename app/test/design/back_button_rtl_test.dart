library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/l10n/l10n.dart';

const String _backArrowFile = 'lib/design/components/back_button.dart';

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

Future<void> pumpControl(
  WidgetTester tester, {
  required Locale locale,
  VoidCallback? onPressed,
}) => tester.pumpWidget(
  MaterialApp(
    theme: SynapseTheme.light,
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: Scaffold(
      appBar: AppBar(
        leading: SynapseBackButton(
          tooltip: 'Back',
          onPressed: onPressed ?? () {},
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('in English the control points left', (tester) async {
    await pumpControl(tester, locale: const Locale('en'));

    expect(find.byIcon(LucideIcons.arrow_left), findsOneWidget);
    expect(find.byIcon(LucideIcons.arrow_right), findsNothing);
  });

  testWidgets('in Arabic the control points right', (tester) async {
    await pumpControl(tester, locale: const Locale('ar'));

    expect(find.byIcon(LucideIcons.arrow_right), findsOneWidget);
    expect(find.byIcon(LucideIcons.arrow_left), findsNothing);
  });

  testWidgets('the chosen glyph is still a working control', (tester) async {
    var presses = 0;
    await pumpControl(
      tester,
      locale: const Locale('ar'),
      onPressed: () => presses++,
    );

    await tester.tap(find.byIcon(LucideIcons.arrow_right));
    await tester.pump();

    expect(presses, 1);
    expect(find.byTooltip('Back'), findsOneWidget);
  });

  testWidgets('the control keeps the bar\'s 48-pixel target', (tester) async {
    await pumpControl(tester, locale: const Locale('en'));

    expect(
      tester.getSize(find.byType(IconButton)),
      const Size.square(SynapseSizing.tapTargetMin),
    );
  });

  test('the back arrow is chosen in exactly one place', () {
    final files = _libraryFiles();
    expect(
      files,
      contains(_backArrowFile),
      reason: 'the guard is looking at the app, not at an empty tree',
    );

    final arrow = RegExp(r'(^|[^A-Za-z_])LucideIcons\.arrow_(left|right)\b');
    final offenders = <String>[];
    for (final file in files) {
      if (file == _backArrowFile) continue;
      final lines = File(file).readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (_isComment(lines[i])) continue;
        if (arrow.hasMatch(lines[i])) {
          offenders.add('$file:${i + 1}|${lines[i].trim()}');
        }
      }
    }

    expect(
      offenders,
      isEmpty,
      reason:
          'a file outside $_backArrowFile names a back arrow. Use '
          'SynapseBackButton, which chooses the glyph from '
          'Directionality.of(context); a fixed glyph sits at the leading edge '
          'pointing into the page in Arabic:'
          '\n${offenders.join('\n')}',
    );
  });
}
