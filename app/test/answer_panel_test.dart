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

AnswerSource source({
  int? marker = 1,
  String title = 'Move-in day',
  String? sourceId,
  String? paper,
  VoidCallback? onTap,
}) => AnswerSource(
  marker: marker,
  title: title,
  sourceId: sourceId,
  paper: paper,
  excerpt: 'The spare key is under the third flowerpot.',
  metadata: 'Saved October 12',
  subtitle: 'Matched on keywords',
  onTap: onTap,
);

void main() {
  testWidgets('a cited answer shows its answer, subtitle, count and card', (
    tester,
  ) async {
    await tester.pumpWidget(
      hosted(
        AnswerPanel(
          text: 'The spare key is under the flowerpot [1].',
          verdict: AnswerVerdict.cited,
          sources: [source()],
        ),
      ),
    );

    expect(find.widgetWithText(AnswerPanel, 'Answer'), findsOneWidget);
    expect(
      find.textContaining('The spare key is under the flowerpot'),
      findsOneWidget,
    );
    expect(find.text('Based on information in your notes.'), findsOneWidget);
    expect(find.text('Sources'), findsOneWidget);
    expect(find.text('1 cited note'), findsOneWidget);
    expect(find.byType(AnswerSourceCard), findsOneWidget);
    expect(find.text('Cited note · Saved October 12'), findsOneWidget);
    expect(numberedChips(), findsOneWidget);
    expect(find.byType(AnswerUnsourcedNotice), findsNothing);
  });

  testWidgets('a CJK-bracket marker draws a chip instead of the bracket', (
    tester,
  ) async {
    await tester.pumpWidget(
      hosted(
        AnswerPanel(
          text: 'The front door code is 4417【1】.',
          verdict: AnswerVerdict.cited,
          sources: [source()],
        ),
      ),
    );

    expect(numberedChips(), findsOneWidget);
    expect(find.textContaining('【1】'), findsNothing);
    expect(find.byType(AnswerUnsourcedNotice), findsNothing);
  });

  testWidgets('a cited source uses its note paper and names its status', (
    tester,
  ) async {
    await tester.pumpWidget(
      hosted(
        AnswerPanel(
          text: 'The spare key is under the flowerpot [1].',
          verdict: AnswerVerdict.cited,
          sources: [source(paper: 'pink')],
        ),
      ),
    );

    final surface = find.descendant(
      of: find.byType(AnswerSourceCard),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Material && widget.color == SynapsePaperTone.pink.paper,
      ),
    );
    expect(surface, findsOneWidget);
    expect(find.text('Cited note · Saved October 12'), findsOneWidget);
    expect(find.text('Cited note · Saved October 12'), findsOneWidget);
  });

  testWidgets('a citation marker is a chip and opens its source', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var opened = 0;
    await tester.pumpWidget(
      hosted(
        AnswerPanel(
          text: 'The spare key is under the flowerpot [1].',
          verdict: AnswerVerdict.cited,
          sources: [source(paper: 'pink', onTap: () => opened++)],
        ),
      ),
    );

    expect(
      find.text('The spare key is under the flowerpot [1].'),
      findsNothing,
      reason: 'the raw bracket should be replaced by a marker',
    );
    expect(find.byType(CitationMarker), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Citation 1')), findsWidgets);

    await tester.tap(find.byType(CitationMarker));
    expect(opened, 1);
    handle.dispose();
  });

  testWidgets('an unresolved marker stays raw and is not tappable', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      hosted(
        AnswerPanel(
          text: 'The key is in the shed [9].',
          verdict: AnswerVerdict.ungrounded,
          rejectedMarkers: const [9],
          sources: [source()],
        ),
      ),
    );

    expect(find.textContaining('[9]'), findsWidgets);
    expect(find.byType(CitationMarker), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Citation 9')), findsNothing);
    handle.dispose();
  });

  testWidgets('two cited passages produce two cards and a plural count', (
    tester,
  ) async {
    await tester.pumpWidget(
      hosted(
        AnswerPanel(
          text:
              'The key is under the flowerpot [1] and the shed key is in the '
              'tin [2].',
          verdict: AnswerVerdict.cited,
          sources: [
            source(),
            source(marker: 2, title: 'Shed notes'),
          ],
        ),
      ),
    );

    expect(find.text('2 cited notes'), findsOneWidget);
    expect(find.byType(AnswerSourceCard), findsNWidgets(2));
    expect(find.textContaining('Cited note'), findsNWidgets(2));
  });

  testWidgets('two passages from one note are one cited note', (tester) async {
    await tester.pumpWidget(
      hosted(
        AnswerPanel(
          text:
              'The key is under the flowerpot [1], and the shed key is in the '
              'tin [2].',
          verdict: AnswerVerdict.cited,
          sources: [
            source(sourceId: 'house'),
            source(marker: 2, title: 'House access details', sourceId: 'house'),
          ],
        ),
      ),
    );

    expect(find.text('1 cited note · 2 passages'), findsOneWidget);
    expect(find.byType(AnswerSourceCard), findsNWidgets(2));
  });

  testWidgets('two cited notes keep the plural note count', (tester) async {
    await tester.pumpWidget(
      hosted(
        AnswerPanel(
          text:
              'The key is under the flowerpot [1] and the shed key is in the '
              'tin [2].',
          verdict: AnswerVerdict.cited,
          sources: [
            source(sourceId: 'house'),
            source(marker: 2, title: 'Shed notes', sourceId: 'shed'),
          ],
        ),
      ),
    );

    expect(find.text('2 cited notes'), findsOneWidget);
    expect(find.byType(AnswerSourceCard), findsNWidgets(2));
  });

  testWidgets('one cited note may carry the answer\'s second marker', (
    tester,
  ) async {
    await tester.pumpWidget(
      hosted(
        AnswerPanel(
          text: 'The integration tests fail locally [2].',
          verdict: AnswerVerdict.cited,
          sources: [
            source(marker: 2, title: 'Standup notes', sourceId: 'standup'),
          ],
          otherSourceCount: 1,
          onViewOtherSources: () {},
        ),
      ),
    );

    expect(find.text('1 cited note'), findsOneWidget);
    expect(numberedChips(), findsOneWidget);
    expect(tester.widget<CitationChip>(numberedChips()).marker, 2);
    expect(find.text('View 1 other retrieved note'), findsOneWidget);
  });

  testWidgets('a long passage is excerpted rather than printed in full', (
    tester,
  ) async {
    final longExcerpt = List.filled(
      80,
      'The spare key is under the third flowerpot.',
    ).join(' ');
    await tester.pumpWidget(
      hosted(
        AnswerPanel(
          text: 'The key is under the flowerpot [1].',
          verdict: AnswerVerdict.cited,
          sources: [
            AnswerSource(
              marker: 1,
              title: 'Move-in day',
              excerpt: longExcerpt,
              metadata: 'Note · Saved October 12',
            ),
          ],
        ),
      ),
    );

    final excerpt = tester.widget<Text>(find.text(longExcerpt));
    expect(excerpt.maxLines, 3);
    expect(excerpt.overflow, TextOverflow.ellipsis);

    expect(tester.getSize(find.byType(AnswerSourceCard)).height, lessThan(320));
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

    expect(find.text('Based on information in your notes.'), findsNothing);
    expect(find.byType(AnswerSourceCard), findsNothing);
    expect(numberedChips(), findsNothing);
    expect(find.byType(AnswerUnsourcedNotice), findsOneWidget);
    expect(find.text('Sources'), findsOneWidget);
    expect(find.text('No notes were cited by this answer.'), findsOneWidget);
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

    expect(find.text('Based on information in your notes.'), findsNothing);
    expect(find.byType(AnswerSourceCard), findsNothing);
    expect(numberedChips(), findsNothing);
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

    expect(find.widgetWithText(AnswerPanel, 'Answer'), findsOneWidget);
    expect(find.byType(AnswerRefusalNotice), findsOneWidget);
    expect(find.text(notInNotesSentinel), findsNothing);
    expect(find.text('Sources'), findsNothing);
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
    expect(find.text('Based on information in your notes.'), findsNothing);
    expect(find.byType(AnswerSourceCard), findsNothing);
    expect(numberedChips(), findsNothing);
    expect(find.text('Sources'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('an uncited candidate is never drawn as a source card', (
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

    expect(find.byType(AnswerSourceCard), findsNothing);
    expect(numberedChips(), findsNothing);
  });

  testWidgets('the cited count names the other retrieved note and opens it', (
    tester,
  ) async {
    var opened = 0;
    await tester.pumpWidget(
      hosted(
        AnswerPanel(
          text: 'The spare key is under the flowerpot [1].',
          verdict: AnswerVerdict.cited,
          sources: [source()],
          otherSourceCount: 1,
          onViewOtherSources: () => opened++,
        ),
      ),
    );

    expect(find.text('1 cited note'), findsOneWidget);
    final action = find.text('View 1 other retrieved note');
    expect(action, findsOneWidget);

    await tester.tap(action);
    expect(opened, 1);
  });

  testWidgets('the other-retrieved action is plural and counted', (
    tester,
  ) async {
    await tester.pumpWidget(
      hosted(
        AnswerPanel(
          text: 'The spare key is under the flowerpot [1].',
          verdict: AnswerVerdict.cited,
          sources: [source()],
          otherSourceCount: 2,
          onViewOtherSources: () {},
        ),
      ),
    );

    expect(find.text('View 2 other retrieved notes'), findsOneWidget);
  });

  testWidgets('no other sources means no other-retrieved action', (
    tester,
  ) async {
    await tester.pumpWidget(
      hosted(
        AnswerPanel(
          text: 'The spare key is under the flowerpot [1].',
          verdict: AnswerVerdict.cited,
          sources: [source()],
        ),
      ),
    );

    expect(find.textContaining('other retrieved'), findsNothing);
  });
}
