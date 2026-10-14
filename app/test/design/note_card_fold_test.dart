library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

import '../support/focus_stops.dart';

const int cardCount = 12;

Widget hosted(Widget child) => MaterialApp(
  theme: SynapseTheme.light,
  home: Scaffold(
    body: Center(child: SizedBox(width: 360, child: child)),
  ),
);

NoteCard card({
  int index = 0,
  bool foldEnabled = true,
  VoidCallback? onTap,
  VoidCallback? onLongPress,
}) => NoteCard(
  key: ValueKey<int>(index),
  title: 'Front door code is 4417. The spare key is under the flowerpot.',
  subtitle: 'matched on keywords',
  citation: const CitationChip(marker: 1),
  foldEnabled: foldEnabled,
  onTap: onTap,
  onLongPress: onLongPress,
);

Matcher offsetCloseTo(Offset expected, double tolerance) => predicate<Offset>(
  (actual) =>
      (actual.dx - expected.dx).abs() <= tolerance &&
      (actual.dy - expected.dy).abs() <= tolerance,
  'within $tolerance of $expected',
);

NoteCardPaperPainter painterOf(WidgetTester tester, {int index = 0}) {
  final paint = tester.widget<CustomPaint>(
    find
        .descendant(
          of: find.byKey(ValueKey<int>(index)),
          matching: find.byType(CustomPaint),
        )
        .first,
  );
  return paint.painter! as NoteCardPaperPainter;
}

NoteCardPaperPainter painterAt(WidgetTester tester, int position) {
  final paint = tester.widget<CustomPaint>(
    find
        .descendant(
          of: find.byType(NoteCard).at(position),
          matching: find.byType(CustomPaint),
        )
        .first,
  );
  return paint.painter! as NoteCardPaperPainter;
}

NoteCardPaperClipper clipperOf(WidgetTester tester, {int index = 0}) {
  final clip = tester.widget<ClipPath>(
    find.descendant(
      of: find.byKey(ValueKey<int>(index)),
      matching: find.byType(ClipPath),
    ),
  );
  return clip.clipper! as NoteCardPaperClipper;
}

void main() {
  testWidgets('a horizontal drag folds the card, continuously', (tester) async {
    await tester.pumpWidget(hosted(card()));
    await tester.pump();

    final cardFinder = find.byKey(const ValueKey<int>(0));
    final topLeft = tester.getTopLeft(cardFinder);
    final size = tester.getSize(cardFinder);
    expect(size.width, 360);
    expect(size.height, greaterThan(0));

    final restingGeometry = painterOf(tester).geometry;
    expect(restingGeometry.isResting, isTrue);

    final sheet = tester.getSize(find.byKey(noteCardGestureKey));
    final resting = painterOf(tester).geometry.fold;
    final cap = SynapsePaper.maxFold(sheet.width, sheet.height);

    final span = sheet.width * SynapsePaper.foldTravelRatio;

    final origin = Offset(sheet.width / 2, sheet.height / 2);
    final gesture = await tester.startGesture(topLeft + origin);
    await tester.pump();

    var previous = resting;
    for (final fraction in [0.2, 0.35, 0.5, 0.65, 0.8, 1.0]) {
      await gesture.moveTo(topLeft + origin + Offset(-span * fraction, 0));
      await tester.pump();

      final geometry = painterOf(tester).geometry;
      final reason = 'at ${(fraction * 100).round()}% of the drag';

      expect(geometry.size, sheet, reason: reason);

      expect(geometry.isAttached, isTrue, reason: reason);
      expect(geometry.isSimple, isTrue, reason: reason);
      expect(geometry.crease.from.dy, closeTo(0, 1e-6), reason: reason);
      expect(geometry.crease.to.dx, closeTo(sheet.width, 1e-6), reason: reason);

      expect(
        geometry.fold,
        closeTo(resting + (cap - resting) * fraction, 1e-6),
        reason: '$reason: the fold is not derived from the drag',
      );

      expect(
        geometry.crease.from,
        offsetCloseTo(
          Offset(sheet.width - 1.4142135623730951 * geometry.fold, 0),
          1e-6,
        ),
        reason: '$reason: the crease is not where the fold says',
      );
      expect(
        geometry.crease.to,
        offsetCloseTo(
          Offset(sheet.width, 1.4142135623730951 * geometry.fold),
          1e-6,
        ),
        reason: '$reason: the crease is not where the fold says',
      );

      expect(
        geometry.fold,
        greaterThan(previous),
        reason: '$reason: the crease did not move with the pointer',
      );
      previous = geometry.fold;
    }

    expect(painterOf(tester).geometry.fold, closeTo(cap, 1e-6));
    expect(painterOf(tester).geometry.fold, greaterThan(restingGeometry.fold));

    await gesture.up();
    await tester.pump();
    await tester.pumpAndSettle();
    expect(painterOf(tester).geometry.isResting, isTrue);

    final second = await tester.startGesture(topLeft + origin);
    await tester.pump();
    await second.moveTo(topLeft + origin + Offset(-span * 0.6, 0));
    await tester.pump();
    expect(painterOf(tester).geometry.isResting, isFalse);
    await second.cancel();
    await tester.pump();
    await tester.pumpAndSettle();
    expect(painterOf(tester).geometry.isResting, isTrue);
  });

  testWidgets('the same drag folds the same, wherever on the card it began', (
    tester,
  ) async {
    await tester.pumpWidget(hosted(card()));
    await tester.pump();

    final topLeft = tester.getTopLeft(find.byKey(const ValueKey<int>(0)));
    final sheet = tester.getSize(find.byKey(noteCardGestureKey));
    final resting = SynapsePaper.restingFold(sheet.height);
    final cap = SynapsePaper.maxFold(sheet.width, sheet.height);
    final span = sheet.width * SynapsePaper.foldTravelRatio;

    final origins = <Offset>[
      Offset(sheet.width - 12, 12),
      Offset(sheet.width / 2, sheet.height / 2),
      Offset(12, sheet.height - 12),
    ];

    final folds = <double>[];
    for (final origin in origins) {
      await tester.pumpWidget(hosted(card()));
      await tester.pumpAndSettle();
      expect(
        painterOf(tester).geometry.isResting,
        isTrue,
        reason: 'the card folded before the drag began at $origin',
      );

      final gesture = await tester.startGesture(topLeft + origin);
      await tester.pump();
      await gesture.moveTo(topLeft + origin + Offset(-span * 0.5, 0));
      await tester.pump();
      folds.add(painterOf(tester).geometry.fold);

      await gesture.up();
      await tester.pumpAndSettle();
    }

    expect(
      folds.toSet(),
      hasLength(1),
      reason: 'the fold depended on where the drag began: $folds',
    );
    expect(folds.first, closeTo((resting + cap) / 2, 1e-6));
  });

  testWidgets('the folded surface obscures the card it covers', (tester) async {
    await tester.pumpWidget(hosted(card()));
    await tester.pump();

    final cardFinder = find.byKey(const ValueKey<int>(0));
    final topLeft = tester.getTopLeft(cardFinder);
    final size = tester.getSize(cardFinder);

    final restingBody = clipperOf(tester)
        .getClip(tester.getSize(find.byKey(noteCardGestureKey)));
    expect(
      restingBody.contains(Offset(size.width - 2, 2)),
      isFalse,
      reason: 'the resting corner is still part of the flat sheet',
    );

    final gesture = await tester.startGesture(
      topLeft + Offset(size.width * 0.5, size.height * 0.6),
    );
    await tester.pump();
    await gesture.moveTo(topLeft + Offset(size.width * 0.4, size.height * 0.8));
    await tester.pump();

    final foldedBody = clipperOf(tester)
        .getClip(tester.getSize(find.byKey(noteCardGestureKey)));
    final geometry = painterOf(tester).geometry;
    expect(geometry.isResting, isFalse);

    expect(foldedBody, isNot(restingBody));

    expect(
      foldedBody.contains(Offset(size.width - 2, 2)),
      isFalse,
      reason: 'the folded corner is still drawn as flat sheet',
    );
    expect(
      foldedBody.contains(Offset(size.width * 0.2, size.height * 0.8)),
      isTrue,
      reason: 'the fold clipped away the part of the card it did not cover',
    );

    expect(
      geometry.foldArea,
      greaterThan(
        SynapsePaper.restingFold(size.height) *
            SynapsePaper.restingFold(size.height),
      ),
    );

    await gesture.up();
    await tester.pump();
  });

  testWidgets(
    'a tap works on the very first frame, before the card is measured',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(hosted(card(onTap: () => taps++)));
      await tester.tap(find.byType(NoteCard));
      expect(taps, 1, reason: 'the card was inert until it had been measured');
    },
  );

  testWidgets('a tap still reaches the tile, and a long press still fires', (
    tester,
  ) async {
    var taps = 0;
    var longPresses = 0;
    await tester.pumpWidget(
      hosted(card(onTap: () => taps++, onLongPress: () => longPresses++)),
    );
    await tester.pump();

    await tester.tap(find.byType(NoteCard));
    await tester.pump();
    expect(taps, 1, reason: 'the fold stole the tap');

    await tester.longPress(find.byType(NoteCard));
    await tester.pump();
    expect(longPresses, 1, reason: 'the fold stole the long press');

    expect(painterOf(tester).geometry.isResting, isTrue);
  });

  testWidgets('a vertical drag scrolls the list and folds nothing', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SynapseTheme.light,
        home: Scaffold(
          body: ListView(
            children: [for (var i = 0; i < cardCount; i++) card(index: i)],
          ),
        ),
      ),
    );
    await tester.pump();

    final scrollable = tester.widget<Scrollable>(find.byType(Scrollable));
    final before = scrollable.controller!.offset;
    final beforeCards = find.byType(NoteCard).evaluate().length;

    await tester.fling(find.byType(ListView), const Offset(0, -240), 1200);
    await tester.pumpAndSettle();

    expect(
      scrollable.controller!.offset,
      greaterThan(before),
      reason: 'the list did not scroll at all',
    );

    final shown = find.byType(NoteCard).evaluate().length;
    expect(shown, greaterThanOrEqualTo(beforeCards - 1));
    expect(shown, greaterThan(0));
    for (var i = 0; i < shown; i++) {
      expect(
        painterAt(tester, i).geometry.isResting,
        isTrue,
        reason: 'card $i folded while the list was scrolling',
      );
    }
  });

  testWidgets('an ineligible card does not fold at all', (tester) async {
    await tester.pumpWidget(hosted(card(foldEnabled: false)));
    await tester.pump();

    final topLeft = tester.getTopLeft(find.byType(NoteCard));
    final paint = tester.widget<CustomPaint>(
      find
          .descendant(
            of: find.byType(NoteCard),
            matching: find.byType(CustomPaint),
          )
          .first,
    );
    final size = tester.getSize(find.byKey(noteCardGestureKey));
    final gesture = await tester.startGesture(
      topLeft + Offset(size.width * 0.8, size.height * 0.5),
    );
    await gesture.moveTo(topLeft + Offset(size.width * 0.2, size.height * 0.9));
    await tester.pump();
    await gesture.up();
    await tester.pump();

    expect(
      (paint.painter! as NoteCardPaperPainter).geometry.isResting,
      isTrue,
      reason: 'an ineligible card folded anyway',
    );
  });

  testWidgets('the fold adds no second focus stop, and no new label', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(hosted(card(onTap: () {})));
    await tester.pump();

    final before = tester.getSemantics(find.byType(NoteCard));
    final beforeLabel = before.getSemanticsData().label;
    expect(beforeLabel, contains('Front door code is 4417.'));
    expect(beforeLabel, contains('matched on keywords'));
    expect(beforeLabel, contains('Citation 1'));
    expect(tapTargetsInside(find.byType(NoteCard)), 1);

    final topLeft = tester.getTopLeft(find.byType(NoteCard));
    final size = tester.getSize(find.byType(NoteCard));
    final gesture = await tester.startGesture(
      topLeft + Offset(size.width * 0.8, size.height * 0.3),
    );
    await tester.pump();
    await gesture.moveTo(topLeft + Offset(size.width * 0.3, size.height * 0.8));
    await tester.pump();

    expect(painterOf(tester).geometry.isResting, isFalse);
    final during = tester.getSemantics(find.byType(NoteCard));
    expect(during.getSemanticsData().label, beforeLabel);
    expect(during.getSemanticsData().hint, before.getSemanticsData().hint);
    expect(during, isSemantics(hasTapAction: true));
    expect(tapTargetsInside(find.byType(NoteCard)), 1);
    expect(
      find.bySemanticsLabel(RegExp('Front door code is 4417.')),
      findsOneWidget,
    );

    await gesture.up();
    await tester.pump();
    handle.dispose();
  });
}
