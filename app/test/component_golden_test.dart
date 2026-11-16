@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_core/synapse_core.dart';
import 'package:synapse_app/design/design.dart';

import 'support/golden_support.dart';

const sampleCard = NoteCard(
  title:
      'Front door code is 4417. The spare key is under the third flowerpot on '
      'the left, behind the lavender.',
  subtitle: 'matched on keywords',
  citation: CitationChip(marker: 1),
);

final samplePreviewCard = NoteCard(
  title: 'Weekend checklist',
  preview: NotePreview.of(
    '- [x] Call mom and dad\n'
    '- [ ] Prep the meals for the week\n'
    '- [ ] Tidy up living spaces\n'
    '- [x] Plan the week + month ahead\n'
    '- [ ] Reward yourself',
  ),
  paper: SynapsePaperTone.blue,
);

final sampleSearchCard = NoteCard(
  title: 'Coffee at home',
  preview: NotePreview.of('Espresso tastes sour when the water is too cold.'),
  paper: SynapsePaperTone.yellow,
  snippet: const CardSnippet(
    'Espresso tastes sour when the water is too cold and bitter when it is too '
    'hot. I settled on 93 degrees for the dark roast.',
    marks: [TextRange(start: 0, end: 8)],
  ),
  caption: 'Matched on keywords · 0.412',
);

final sampleChecklistSearchCard = NoteCard(
  title: 'Weekend checklist',
  preview: NotePreview.of(
    '- [ ] Prep the meals for the week\n- [x] Call mom and dad\n',
  ),
  paper: SynapsePaperTone.blue,
  snippet: CardSnippet.fromPassage(
    '- Prep the meals for the week\n- Call mom and dad\n',
    source: '- [ ] Prep the meals for the week\n- [x] Call mom and dad\n',
    marks: const [TextRange(start: 2, end: 6)],
  ),
  caption: 'Matched on keywords · 0.412',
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
      await tester.pumpWidget(
        goldenSurfaceFor(sampleCard, brightness, size: const Size(360, 280)),
      );
      await tester.pumpAndSettle();

      await expectLater(
        find.byKey(goldenSurface),
        matchesGoldenFile('goldens/note_card_$mode.png'),
      );
    });

    testWidgets('the note preview golden — $mode', (tester) async {
      await tester.pumpWidget(
        goldenSurfaceFor(
          samplePreviewCard,
          brightness,
          size: const Size(360, 280),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(
        find.byKey(goldenSurface),
        matchesGoldenFile('goldens/note_card_preview_$mode.png'),
      );
    });

    testWidgets('the search card golden — $mode', (tester) async {
      await tester.pumpWidget(
        goldenSurfaceFor(
          sampleSearchCard,
          brightness,
          size: const Size(360, 280),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(
        find.byKey(goldenSurface),
        matchesGoldenFile('goldens/note_card_search_$mode.png'),
      );
    });

    testWidgets('the checklist search card golden — $mode', (tester) async {
      await tester.pumpWidget(
        goldenSurfaceFor(
          sampleChecklistSearchCard,
          brightness,
          size: const Size(360, 280),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(LucideIcons.square), findsOneWidget);
      expect(find.byIcon(LucideIcons.square_check), findsOneWidget);

      await expectLater(
        find.byKey(goldenSurface),
        matchesGoldenFile('goldens/note_card_search_checklist_$mode.png'),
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
