@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

import 'support/golden_support.dart';

const Key goldenSurface = Key('golden-surface');

Widget goldenSurfaceFor(
  Widget child,
  Brightness brightness, {
  Size size = const Size(360, 120),
}) {
  final base = brightness == Brightness.light
      ? SynapseTheme.light
      : SynapseTheme.dark;

  return MaterialApp(
    debugShowCheckedModeBanner: false,

    theme: base.copyWith(textTheme: base.textTheme.apply(fontFamily: 'Roboto')),
    home: Scaffold(
      body: Center(
        child: RepaintBoundary(
          key: goldenSurface,
          child: SizedBox.fromSize(
            size: size,
            child: ColoredBox(
              color: base.colorScheme.surface,
              child: Center(
                child: Padding(padding: const EdgeInsets.all(16), child: child),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

const sampleCard = NoteCard(
  title:
      'Front door code is 4417. The spare key is under the third flowerpot on '
      'the left, behind the lavender.',
  subtitle: 'matched on keywords',
  citation: CitationChip(marker: 1),
);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    ensureGoldenDirectory();
    await loadTestFonts();
  });

  for (final brightness in Brightness.values) {
    final mode = brightness.name;

    testWidgets('the note card golden — $mode', (tester) async {
      await tester.pumpWidget(goldenSurfaceFor(sampleCard, brightness));
      await tester.pumpAndSettle();

      await expectLater(
        find.byKey(goldenSurface),
        matchesGoldenFile('goldens/note_card_$mode.png'),
      );
    });

    testWidgets('the citation chip golden — $mode', (tester) async {
      await tester.pumpWidget(
        goldenSurfaceFor(
          const CitationChip(marker: 1),
          brightness,
          size: const Size(120, 120),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(
        find.byKey(goldenSurface),
        matchesGoldenFile('goldens/citation_chip_$mode.png'),
      );
    });
  }
}
