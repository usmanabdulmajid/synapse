library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_core/synapse_core.dart';

Widget hosted(Widget child) => MaterialApp(
  theme: SynapseTheme.light,
  home: Scaffold(
    body: Center(child: SizedBox(width: 400, child: child)),
  ),
);

Finder numberedChips() => find.byWidgetPredicate(
  (widget) => widget is CitationChip && widget.marker != null,
  description: 'a numbered CitationChip',
);

Finder uncitedChips() => find.byWidgetPredicate(
  (widget) => widget is CitationChip && widget.marker == null,
  description: 'an uncited CitationChip',
);

AnswerSource source({int? marker = 1}) => AnswerSource(
  marker: marker,
  title: 'The spare key is under the third flowerpot.',
  subtitle: 'matched on keywords',
);

void main() {
  testWidgets('a cited answer is presented as sourced', (tester) async {
    await tester.pumpWidget(
      hosted(
        AnswerPanel(
          text: 'The spare key is under the flowerpot [1].',
          verdict: AnswerVerdict.cited,
          citedMarkers: const [1],
          sources: [source()],
        ),
      ),
    );

    expect(find.byType(AnswerCitationSummary), findsOneWidget);
    expect(numberedChips(), findsWidgets);

    expect(find.byType(AnswerUnsourcedNotice), findsNothing);

    expect(find.byType(NoteCard), findsOneWidget);
  });

  testWidgets('an uncited answer is never presented as sourced', (
    tester,
  ) async {
    await tester.pumpWidget(
      hosted(
        AnswerPanel(
          text: 'The key is somewhere in the house, I think.',
          verdict: AnswerVerdict.uncited,

          sources: [source(marker: 1)],
        ),
      ),
    );

    expect(find.byType(AnswerCitationSummary), findsNothing);
    expect(
      numberedChips(),
      findsNothing,
      reason: 'an uncited answer rendered with a numbered citation marker',
    );

    expect(find.byType(AnswerUnsourcedNotice), findsOneWidget);
  });

  testWidgets('an ungrounded answer is never presented as sourced', (
    tester,
  ) async {
    await tester.pumpWidget(
      hosted(
        AnswerPanel(
          text: 'The key is in the shed [7].',
          verdict: AnswerVerdict.ungrounded,
          rejectedMarkers: const [7],
          sources: [source(marker: 1)],
        ),
      ),
    );

    expect(find.byType(AnswerCitationSummary), findsNothing);
    expect(
      numberedChips(),
      findsNothing,
      reason: 'a hallucinated citation was rendered as a real one',
    );
    expect(find.byType(AnswerUnsourcedNotice), findsOneWidget);

    expect(find.textContaining('[7]'), findsWidgets);
  });

  testWidgets('a refusal is shown as "not in your notes", not as an answer', (
    tester,
  ) async {
    await tester.pumpWidget(
      hosted(
        const AnswerPanel(
          text: notInNotesSentinel,
          verdict: AnswerVerdict.refusal,
        ),
      ),
    );

    expect(find.byType(AnswerRefusalNotice), findsOneWidget);

    expect(find.text(notInNotesSentinel), findsNothing);
    expect(find.byType(AnswerCitationSummary), findsNothing);
    expect(find.byType(AnswerUnsourcedNotice), findsNothing);
  });

  testWidgets('no provenance is claimed while text is still arriving', (
    tester,
  ) async {
    await tester.pumpWidget(
      hosted(
        AnswerPanel(
          text: 'The spare key is ',
          verdict: AnswerVerdict.cited,
          isStreaming: true,
          sources: [source()],
        ),
      ),
    );

    expect(find.text('The spare key is '), findsOneWidget);

    expect(find.byType(AnswerCitationSummary), findsNothing);
    expect(numberedChips(), findsNothing);
    expect(find.byType(NoteCard), findsNothing);
  });

  testWidgets('an untraceable answer shows no source cards at all', (
    tester,
  ) async {
    await tester.pumpWidget(
      hosted(
        AnswerPanel(
          text: 'The key is somewhere in the house, I think.',
          verdict: AnswerVerdict.uncited,
          sources: [source(marker: null)],
        ),
      ),
    );

    expect(find.byType(NoteCard), findsNothing);
    expect(uncitedChips(), findsNothing);
  });
}
