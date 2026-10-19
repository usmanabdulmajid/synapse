library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_core/synapse_core.dart';
import 'package:synapse_app/design/design.dart';

Future<void> pumpCard(
  WidgetTester tester,
  NoteCard card, {
  double scale = 1,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: SynapseTheme.light,
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(390, 844),
          textScaler: TextScaler.linear(scale),
        ),
        child: Scaffold(
          body: ListView(children: [SizedBox(width: 390, child: card)]),
        ),
      ),
    ),
  );
  await tester.pump();
}

NoteCard searchCard({String? caption, int first = 0, int last = 6}) => NoteCard(
  title: 'Coffee at home',
  preview: NotePreview.of('The note body, which a search card does not show.'),
  paper: SynapsePaperTone.yellow,
  snippet: CardSnippet(
    'Espresso tastes sour when the water is too cold.',
    marks: [TextRange(start: first, end: last)],
  ),
  caption: caption,
);

void main() {
  group('a snippet', () {
    testWidgets('replaces the preview rather than joining it', (tester) async {
      await pumpCard(tester, searchCard());
      expect(
        find.textContaining('Espresso tastes sour', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('The note body', findRichText: true),
        findsNothing,
        reason: 'a card has one body: the snippet is it',
      );
    });

    testWidgets(
      'paints the query’s range in the paper’s ink, not the theme’s',
      (tester) async {
        await pumpCard(tester, searchCard(first: 0, last: 8));
        final rich = tester.widget<RichText>(
          find.textContaining('Espresso tastes sour', findRichText: true),
        );
        final texts = <TextSpan>[];
        void collect(InlineSpan span) {
          if (span is TextSpan) {
            if (span.text != null) texts.add(span);
            for (final child in span.children ?? const <InlineSpan>[]) {
              collect(child);
            }
          }
        }

        collect(rich.text);
        final marked = texts.where((span) => span.text == 'Espresso').toList();
        expect(marked, hasLength(1));
        expect(marked.single.style?.fontWeight, FontWeight.w600);
        expect(
          marked.single.style?.backgroundColor,
          SynapsePaperTone.yellow.ink.withValues(
            alpha: SynapsePaperTone.markWash,
          ),
        );
        expect(marked.single.style?.color, SynapsePaperTone.yellow.ink);

        expect(
          texts
              .firstWhere(
                (span) =>
                    span.text == ' tastes sour when the water is too cold.',
              )
              .style,
          isNull,
          reason: 'unmarked runs inherit the body style',
        );
      },
    );

    testWidgets('is capped at three lines', (tester) async {
      await pumpCard(
        tester,
        NoteCard(
          title: 'Long passage',
          preview: NotePreview.empty,
          paper: SynapsePaperTone.yellow,
          snippet: CardSnippet(List.filled(40, 'word').join(' ')),
          caption: 'Matched on keywords · 0.412',
        ),
      );
      final body = tester.widget<Text>(
        find.descendant(
          of: find.byType(MarkedText),
          matching: find.byType(Text),
        ),
      );
      expect(body.maxLines, noteCardSnippetLines);
      expect(tester.takeException(), isNull);
    });
  });

  group('a caption', () {
    testWidgets('is one line, drawn small and ellipsised', (tester) async {
      await pumpCard(
        tester,
        searchCard(caption: 'Matched on keywords · 0.412'),
      );
      final caption = tester.widget<Text>(
        find.text('Matched on keywords · 0.412'),
      );
      expect(caption.maxLines, 1);
      expect(caption.overflow, TextOverflow.ellipsis);
      expect(caption.style?.fontSize, SynapseTypeScale.sm);
    });

    testWidgets('is absent when the card has none', (tester) async {
      await pumpCard(tester, searchCard());

      expect(find.textContaining('Matched on'), findsNothing);
    });
  });

  group('the sheet holds everything', () {
    for (final scale in [1.0, 2.0, 3.2]) {
      testWidgets('title, snippet and caption fit at $scale×', (tester) async {
        await pumpCard(
          tester,
          searchCard(caption: 'Matched on keywords · 0.412'),
          scale: scale,
        );
        expect(tester.takeException(), isNull);
        final sheet = tester.getSize(
          find
              .descendant(
                of: find.byType(NoteCard),
                matching: find.byType(ClipPath),
              )
              .first,
        );
        expect(sheet.height, SynapsePaper.cardHeight);
      });
    }
  });

  group('a card with no slots', () {
    testWidgets('draws exactly what it drew before: no caption, preview body', (
      tester,
    ) async {
      await pumpCard(
        tester,
        NoteCard(
          title: 'Coffee at home',
          preview: NotePreview.of('The note body.'),
          paper: SynapsePaperTone.yellow,
        ),
      );
      expect(
        find.textContaining('The note body', findRichText: true),
        findsOneWidget,
      );
      expect(find.byType(MarkedText), findsNothing);
      expect(find.textContaining('Matched on'), findsNothing);
    });
  });
}
