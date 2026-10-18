library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_core/synapse_core.dart';
import 'package:synapse_app/design/design.dart';

final TextStyle bodyStyle = SynapseNoteType.body(SynapseTheme.light);

Future<void> pumpCard(
  WidgetTester tester, {
  required NoteCard card,
  double width = 390,
  double scale = 1,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: SynapseTheme.light,
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 844),
          textScaler: TextScaler.linear(scale),
        ),
        child: Scaffold(
          body: ListView(
            children: [SizedBox(width: width, child: card)],
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

NoteCard previewCard(
  String body, {
  String title = 'A note',
  SynapsePaperTone tone = SynapsePaperTone.neutral,
  VoidCallback? onTap,
  VoidCallback? onDelete,
}) => NoteCard(
  title: title,
  preview: NotePreview.of(body),
  paper: tone,
  onTap: onTap,
  onDelete: onDelete,
);

NotePreviewPlan planOf(
  String body, {
  double width = 300,
  double height = 146,
  double scale = 1,
}) => NotePreviewPlan.fit(
  preview: NotePreview.of(body),
  style: bodyStyle,
  width: width,
  height: height,
  textScaler: TextScaler.linear(scale),
);

void main() {
  group('the title', () {
    testWidgets('is two lines at most, ellipsised, and left-aligned', (
      tester,
    ) async {
      const longTitle =
          'A title that is far too long for two lines of a card and must be '
          'truncated rather than allowed to push the preview off the paper';
      await pumpCard(tester, card: previewCard('Milk', title: longTitle));

      final title = tester.widget<Text>(find.text(longTitle));
      expect(title.maxLines, 2);
      expect(title.overflow, TextOverflow.ellipsis);
      expect(title.style?.fontSize, SynapseNoteType.bodyFontSize + 1);
      expect(title.style?.fontWeight, FontWeight.w600);
      expect(title.textAlign, isNull, reason: 'left by default, never centred');

      expect(tester.getTopLeft(find.text(longTitle)).dx, SynapseSpacing.lg);
    });

    testWidgets('an empty title costs no space', (tester) async {
      await pumpCard(tester, card: previewCard('Milk', title: '   '));
      final preview = tester.getTopLeft(find.byKey(noteCardPreviewKey));

      expect(preview.dy, SynapseSpacing.lg);
    });
  });

  group('the body', () {
    testWidgets('is drawn at the editor’s body size', (tester) async {
      await pumpCard(tester, card: previewCard('Milk and eggs.'));

      final rich = tester.widget<RichText>(
        find.descendant(
          of: find.byKey(noteCardPreviewKey),
          matching: find.byType(RichText),
        ),
      );
      final span = (rich.text as TextSpan).children!.single as TextSpan;
      expect(span.style?.fontSize, SynapseNoteType.bodyFontSize);
      expect(span.style?.fontSize, 16);
    });

    test(
      'a long paragraph is capped at six lines and its short sibling is not',
      () {
        final long = planOf(
          List.filled(40, 'word').join(' '),
          width: 260,
          height: 1000,
        );
        final short = planOf('Milk and eggs.', width: 260, height: 1000);
        final longRow = long.rows.single as NotePreviewTextRow;
        final shortRow = short.rows.single as NotePreviewTextRow;
        expect(longRow.maxLines, notePreviewTextLines);
        expect(shortRow.maxLines, 1);
      },
    );

    test('a paragraph that fits inside the height is not told it was cut', () {
      final plan = planOf('Milk and eggs.', height: 60);
      expect(plan.rows, hasLength(1));
      expect(plan.rows.single, isA<NotePreviewTextRow>());
      expect(plan.rows.any((row) => row is NotePreviewEllipsisRow), isFalse);
    });

    test('bold and italic arrive without their markers', () {
      final plan = planOf('Mix **two** eggs with *milk*.');
      final row = plan.rows.single as NotePreviewTextRow;
      final text = row.spans.map((span) => span.text).join();
      expect(text, 'Mix two eggs with milk.');
      expect(row.spans.any((span) => span.strong), isTrue);
      expect(row.spans.any((span) => span.emphasis), isTrue);
    });
  });

  group('lists', () {
    test('a bulleted list keeps four items and says there were more', () {
      final plan = planOf('- one\n- two\n- three\n- four\n- five', height: 300);
      final rows = plan.rows.whereType<NotePreviewListRow>().toList();
      expect(rows, hasLength(4));
      expect(rows.map((row) => row.marker), everyElement('•'));
      expect(rows.map((row) => row.spans.single.text), [
        'one',
        'two',
        'three',
        'four',
      ]);
      expect(plan.rows.last, isA<NotePreviewEllipsisRow>());
    });

    test('a list of exactly four ends without an ellipsis', () {
      final plan = planOf('- one\n- two\n- three\n- four', height: 300);
      expect(plan.rows.whereType<NotePreviewListRow>(), hasLength(4));
      expect(plan.rows.any((row) => row is NotePreviewEllipsisRow), isFalse);
    });

    test('a numbered list keeps the author’s numbers', () {
      final plan = planOf('3. three\n4. four\n5. five', height: 300);
      final rows = plan.rows.whereType<NotePreviewListRow>().toList();
      expect(rows.map((row) => row.marker), ['3.', '4.', '5.']);
    });

    testWidgets('the markers are drawn, not stored', (tester) async {
      await pumpCard(tester, card: previewCard('- one\n- two'));
      expect(find.text('•'), findsNWidgets(2));
      expect(find.textContaining('- one'), findsNothing);
    });
  });

  group('checklists', () {
    testWidgets('show the states the note stores, read-only', (tester) async {
      await pumpCard(
        tester,
        card: previewCard('- [x] milk\n- [ ] eggs\n- [x] bread'),
      );
      final checked = find.byIcon(LucideIcons.square_check);
      final unchecked = find.byIcon(LucideIcons.square);
      expect(checked, findsNWidgets(2));
      expect(unchecked, findsOneWidget);

      expect(find.textContaining('[ ]'), findsNothing);
      expect(find.textContaining('[x]'), findsNothing);
    });

    testWidgets('tapping a box does not tick the note', (tester) async {
      var tapped = 0;
      await pumpCard(
        tester,
        card: previewCard('- [ ] eggs', onTap: () => tapped++),
      );
      final box = find.byIcon(LucideIcons.square);
      await tester.tap(box, warnIfMissed: false);
      await tester.pump();

      expect(tapped, 1);
      expect(find.byIcon(LucideIcons.square), findsOneWidget);
    });

    test('a run of five keeps four and records the omission', () {
      final plan = planOf(
        '- [x] a\n- [ ] b\n- [x] c\n- [ ] d\n- [x] e',
        height: 300,
      );
      final rows = plan.rows.whereType<NotePreviewCheckRow>().toList();
      expect(rows, hasLength(4));
      expect(rows.map((row) => row.checked), [true, false, true, false]);
      expect(plan.rows.last, isA<NotePreviewEllipsisRow>());
    });
  });

  group('mixed and image-first notes', () {
    test('a paragraph then a list keeps the note’s order', () {
      final plan = planOf('Intro line.\n\n- one\n- two', height: 300);
      expect(plan.rows.first, isA<NotePreviewTextRow>());
      expect(
        plan.rows.whereType<NotePreviewListRow>().map((row) => row.marker),
        ['•', '•'],
      );
    });

    testWidgets('an image-first note shows an icon, not a picture', (
      tester,
    ) async {
      await pumpCard(
        tester,
        card: previewCard('![a cat](synapse-attachment:att-1)\n\nAfter it.'),
      );
      expect(find.byIcon(LucideIcons.image), findsOneWidget);

      expect(find.byType(Image), findsNothing);

      final icon = tester.getTopLeft(find.byIcon(LucideIcons.image));
      final after = tester.getTopLeft(find.text('After it.'));
      expect(icon.dy, lessThan(after.dy));
    });

    testWidgets('an empty body draws no preview at all', (tester) async {
      await pumpCard(tester, card: previewCard('   \n\n'));
      expect(find.byKey(noteCardPreviewKey), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('the paper holds, whatever it is asked to hold', () {
    for (final scale in [1.0, 2.0, 3.2]) {
      testWidgets('nothing overflows at $scale× text scale', (tester) async {
        await pumpCard(
          tester,
          scale: scale,
          card: previewCard(
            '# A heading\n\n'
            'A long paragraph that has to wrap across the paper several times '
            'before it is allowed to stop.\n\n'
            '- first item that is also quite long and may wrap\n'
            '- second\n'
            '- third\n'
            '- fourth\n'
            '- fifth, which is the one that is dropped\n\n'
            '![x](synapse-attachment:a)\n',
            title:
                'A title that is long enough to take both of its lines '
                'and then some more',
          ),
        );
        expect(tester.takeException(), isNull);
        final body = tester.getSize(find.byKey(noteCardPreviewKey));
        expect(
          body.height,
          lessThanOrEqualTo(SynapsePaper.cardHeight),
          reason: 'the preview was given more than the paper',
        );

        expect(
          find.descendant(
            of: find.byKey(noteCardPreviewKey),
            matching: find.byType(Scrollable),
          ),
          findsNothing,
        );
      });
    }

    testWidgets('the paper is the width it was given, not its content’s', (
      tester,
    ) async {
      await pumpCard(tester, card: previewCard('Hi'));
      final clip = tester.getSize(
        find
            .descendant(
              of: find.byType(NoteCard),
              matching: find.byType(ClipPath),
            )
            .first,
      );

      final list = tester.getSize(find.byType(ListView));
      expect(clip.width, list.width);
      expect(clip.height, SynapsePaper.cardHeight);
    });

    testWidgets('a tap on the paper’s empty half still opens the note', (
      tester,
    ) async {
      var taps = 0;
      await pumpCard(tester, card: previewCard('Hi', onTap: () => taps++));
      final card = tester.getRect(find.byType(NoteCard));

      await tester.tapAt(Offset(card.center.dx, card.top + 150));
      await tester.pump();
      expect(taps, 1);
    });

    testWidgets('a narrow card still plans inside its width', (tester) async {
      await pumpCard(
        tester,
        card: previewCard(
          '- a fairly long item that wraps at this width\n- b\n- c\n- d',
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: SynapseTheme.light,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 260,
                child: previewCard('- a fairly long item\n- b\n- c\n- d'),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });

  group('the paper the note chose', () {
    testWidgets('paints the face and the folded corner in the same tone', (
      tester,
    ) async {
      await pumpCard(
        tester,
        card: previewCard('Milk', tone: SynapsePaperTone.yellow),
      );
      final painter =
          tester
                  .widget<CustomPaint>(
                    find
                        .descendant(
                          of: find.byKey(noteCardGestureKey),
                          matching: find.byType(CustomPaint),
                        )
                        .first,
                  )
                  .painter
              as NoteCardPaperPainter;
      expect(painter.paper, SynapsePaperTone.yellow.paper);
      expect(painter.back, SynapsePaperTone.yellow.back);
      expect(painter.crease, SynapsePaperTone.yellow.crease);
      expect(painter.creaseShadow, SynapsePaperTone.yellow.creaseShadow);
    });

    testWidgets('two notes are two colours', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: SynapseTheme.light,
          home: Scaffold(
            body: ListView(
              children: [
                SizedBox(
                  width: 390,
                  child: previewCard('One', tone: SynapsePaperTone.pink),
                ),
                SizedBox(
                  width: 390,
                  child: previewCard('Two', tone: SynapsePaperTone.blue),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      final painters = tester
          .widgetList<CustomPaint>(
            find.descendant(
              of: find.byKey(noteCardGestureKey),
              matching: find.byType(CustomPaint),
            ),
          )
          .map((paint) => paint.painter)
          .whereType<NoteCardPaperPainter>()
          .map((painter) => painter.paper)
          .toSet();
      expect(painters, {
        SynapsePaperTone.pink.paper,
        SynapsePaperTone.blue.paper,
      });
    });

    testWidgets('text is the tone’s ink, not the theme’s', (tester) async {
      await pumpCard(
        tester,
        card: previewCard('Milk', tone: SynapsePaperTone.blue),
      );
      final title = tester.widget<Text>(find.text('A note'));
      expect(title.style?.color, SynapsePaperTone.blue.ink);
    });

    testWidgets('a coloured card folds to the same geometry as a neutral one', (
      tester,
    ) async {
      NoteCardPaperPainter painterFor() =>
          tester
                  .widget<CustomPaint>(
                    find
                        .descendant(
                          of: find.byKey(noteCardGestureKey),
                          matching: find.byType(CustomPaint),
                        )
                        .first,
                  )
                  .painter
              as NoteCardPaperPainter;

      await pumpCard(tester, card: previewCard('Milk'));
      final neutral = painterFor().geometry;
      await pumpCard(
        tester,
        card: previewCard('Milk', tone: SynapsePaperTone.lavender),
      );
      final coloured = painterFor().geometry;
      expect(coloured.foldedCorner, neutral.foldedCorner);
      expect(coloured.size, neutral.size);
    });
  });
}
