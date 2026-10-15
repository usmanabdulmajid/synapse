library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

import '../support/focus_stops.dart';

const int cardCount = 12;

final Duration armHold =
    SynapseMotion.foldArm + const Duration(milliseconds: 40);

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
  VoidCallback? onDelete,
  VoidCallback? onShare,
}) => NoteCard(
  key: ValueKey<int>(index),
  title: 'Front door code is 4417. The spare key is under the flowerpot.',
  subtitle: 'matched on keywords',
  citation: const CitationChip(marker: 1),
  foldEnabled: foldEnabled,
  onTap: onTap,
  onLongPress: onLongPress,
  onDelete: onDelete,
  onShare: onShare,
);

Widget listOf(int count) => MaterialApp(
  theme: SynapseTheme.light,
  home: Scaffold(
    body: ListView(children: [for (var i = 0; i < count; i++) card(index: i)]),
  ),
);

Matcher offsetCloseTo(Offset expected, double tolerance) => predicate<Offset>(
  (actual) =>
      (actual.dx - expected.dx).abs() <= tolerance &&
      (actual.dy - expected.dy).abs() <= tolerance,
  'within $tolerance of $expected',
);

NoteCardPaperPainter painterOf(WidgetTester tester, {int index = 0}) =>
    painterOfCard(tester, find.byKey(ValueKey<int>(index)));

NoteCardPaperPainter painterOfCard(WidgetTester tester, Finder card) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(of: card, matching: find.byType(CustomPaint)).first,
  );
  return paint.painter! as NoteCardPaperPainter;
}

NoteCardPaperPainter painterAt(WidgetTester tester, int position) =>
    painterOfCard(tester, find.byType(NoteCard).at(position));

NoteCardPaperClipper clipperOf(WidgetTester tester, {int index = 0}) {
  final clip = tester.widget<ClipPath>(
    find.descendant(
      of: find.byKey(ValueKey<int>(index)),
      matching: find.byType(ClipPath),
    ),
  );
  return clip.clipper! as NoteCardPaperClipper;
}

Future<TestGesture> press(WidgetTester tester, Offset global) async {
  final gesture = await tester.startGesture(global);
  await tester.pump(armHold);
  return gesture;
}

Rect sheetRect(WidgetTester tester, {int index = 0}) => tester.getRect(
  find.descendant(
    of: find.byKey(ValueKey<int>(index)),
    matching: find.byKey(noteCardGestureKey),
  ),
);

void main() {
  testWidgets(
    'nothing folds and nothing highlights before the press is armed',
    (tester) async {
      await tester.pumpWidget(hosted(card(onDelete: () {}, onShare: () {})));
      await tester.pump();

      final topLeft = tester.getTopLeft(find.byKey(const ValueKey<int>(0)));
      final sheet = sheetRect(tester).size;
      final resting = painterOf(tester).geometry.fold;
      final origin = topLeft + Offset(sheet.width / 2, sheet.height / 2);

      final gesture = await tester.startGesture(origin);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveTo(origin + const Offset(-120, 0));
      await tester.pump();
      expect(
        painterOf(tester).geometry.fold,
        closeTo(resting, 1e-9),
        reason: 'the card folded before the press was recognised',
      );
      expect(
        find.byKey(noteCardActionStripKey),
        findsNothing,
        reason: 'the actions were revealed before the press was recognised',
      );

      await gesture.moveTo(origin + const Offset(0, 120));
      await tester.pump();
      expect(painterOf(tester).geometry.fold, closeTo(resting, 1e-9));
      expect(find.byKey(noteCardActionStripKey), findsNothing);

      await gesture.up();
      await tester.pumpAndSettle();
      expect(painterOf(tester).geometry.isResting, isTrue);
    },
  );

  testWidgets('a press short of the arming duration does not arm the fold', (
    tester,
  ) async {
    await tester.pumpWidget(hosted(card()));
    await tester.pump();

    final sheet = sheetRect(tester);
    final resting = painterOf(tester).geometry.fold;
    final span = SynapsePaper.foldTravelSpan(sheet.width);
    final across = span * 1.4142135623730951;
    final origin = sheet.center;

    final quick = await tester.startGesture(origin);
    await tester.pump(const Duration(milliseconds: 120));
    await quick.moveTo(origin + Offset(-across * 0.5, 0));
    await tester.pump();
    expect(
      painterOf(tester).geometry.fold,
      closeTo(resting, 1e-9),
      reason: 'a 120 ms touch armed the fold',
    );
    await quick.up();
    await tester.pumpAndSettle();

    final held = await press(tester, origin);
    await held.moveTo(origin + Offset(-across * 0.5, 0));
    await tester.pump();
    expect(
      painterOf(tester).geometry.fold,
      greaterThan(resting),
      reason: 'the same drag folded nothing after a recognised press',
    );
    await held.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a downward drag folds toward the lower region of the card', (
    tester,
  ) async {
    await tester.pumpWidget(listOf(cardCount));
    await tester.pump();

    final controller = tester
        .widget<Scrollable>(find.byType(Scrollable))
        .controller!;

    controller.jumpTo(80);
    await tester.pump();
    final scrollBefore = controller.offset;

    final target = find.byType(NoteCard).at(1);
    final sheet = tester.getRect(
      find.descendant(of: target, matching: find.byKey(noteCardGestureKey)),
    );
    final resting = painterOfCard(tester, target).geometry.fold;
    final cap = SynapsePaper.maxFold(sheet.width, sheet.height);
    final span = SynapsePaper.foldTravelSpan(sheet.width);
    final across = span * 1.4142135623730951;
    final origin = sheet.topLeft + Offset(sheet.width / 2, sheet.height * 0.3);

    final gesture = await press(tester, origin);

    expect(painterOfCard(tester, target).geometry.isResting, isTrue);
    expect(painterOfCard(tester, target).geometry.fold, closeTo(resting, 1e-9));

    var previous = resting;
    for (final fraction in [0.25, 0.5, 0.75, 1.0]) {
      await gesture.moveTo(origin + Offset(0, across * fraction));
      await tester.pump();

      final geometry = painterOfCard(tester, target).geometry;
      final reason = 'at ${(fraction * 100).round()}% of a downward drag';
      expect(
        controller.offset,
        closeTo(scrollBefore, 1e-9),
        reason: '$reason: the list scrolled instead of the card folding',
      );
      expect(
        geometry.fold,
        closeTo(resting + (cap - resting) * fraction, 1e-6),
        reason: '$reason: the fold is not derived from the downward travel',
      );
      expect(
        geometry.fold,
        greaterThan(previous),
        reason: '$reason: the crease did not move with the pointer',
      );
      expect(geometry.isAttached, isTrue, reason: reason);
      expect(geometry.isSimple, isTrue, reason: reason);
      previous = geometry.fold;
    }

    final geometry = painterOfCard(tester, target).geometry;
    expect(geometry.fold, closeTo(cap, 1e-6));
    expect(geometry.crease.to.dy, closeTo(sheet.height, 1e-6));
    expect(
      geometry.crease.to.dy,
      greaterThan(0.9 * sheet.height),
      reason: 'the downward drag did not reach the bottom of the card',
    );

    expect(geometry.crease.to.dy, greaterThan(189));
    expect(geometry.fold, greaterThan(210 / 1.4142135623730951 * 0.9));
    expect(geometry.foldedCorner.dy, lessThanOrEqualTo(sheet.height));
    expect(geometry.foldedCorner.dx, greaterThan(0));
    expect(geometry.isAttached, isTrue);
    expect(geometry.isSimple, isTrue);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(controller.offset, closeTo(scrollBefore, 1e-9));
  });

  testWidgets('a leftward drag folds the card, continuously', (tester) async {
    await tester.pumpWidget(hosted(card()));
    await tester.pump();

    final cardFinder = find.byKey(const ValueKey<int>(0));
    final topLeft = tester.getTopLeft(cardFinder);
    final size = tester.getSize(cardFinder);
    expect(size.width, 360);
    expect(
      tester.getSize(find.byKey(noteCardGestureKey)).height,
      SynapsePaper.cardHeight,
    );

    final restingGeometry = painterOf(tester).geometry;
    expect(restingGeometry.isResting, isTrue);

    final sheet = tester.getSize(find.byKey(noteCardGestureKey));
    final resting = painterOf(tester).geometry.fold;
    final cap = SynapsePaper.maxFold(sheet.width, sheet.height);

    final span = SynapsePaper.foldTravelSpan(sheet.width);
    final across = span * 1.4142135623730951;

    final origin = Offset(sheet.width / 2, sheet.height / 2);
    final gesture = await press(tester, topLeft + origin);

    var previous = resting;
    for (final fraction in [0.2, 0.35, 0.5, 0.65, 0.8, 1.0]) {
      await gesture.moveTo(topLeft + origin + Offset(-across * fraction, 0));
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

    final second = await press(tester, topLeft + origin);
    await second.moveTo(topLeft + origin + Offset(-across * 0.6, 0));
    await tester.pump();
    expect(painterOf(tester).geometry.isResting, isFalse);
    await second.cancel();
    await tester.pump();
    await tester.pumpAndSettle();
    expect(painterOf(tester).geometry.isResting, isTrue);
  });

  testWidgets('the fold keeps changing across a long diagonal drag', (
    tester,
  ) async {
    await tester.pumpWidget(hosted(card()));
    await tester.pump();

    final sheet = sheetRect(tester);
    final topLeft = sheet.topLeft;
    final resting = painterOf(tester).geometry.fold;
    final cap = SynapsePaper.maxFold(sheet.width, sheet.height);
    final span = SynapsePaper.foldTravelSpan(sheet.width);
    expect(span, closeTo(229.1026, 1e-4));

    final origin = Offset(280, 30);

    Future<double> foldAfter(double d) async {
      await tester.pumpWidget(hosted(card()));
      await tester.pumpAndSettle();
      final gesture = await press(tester, topLeft + origin);
      await gesture.moveTo(
        topLeft +
            origin +
            Offset(-d / 1.4142135623730951, d / 1.4142135623730951),
      );
      await tester.pump();
      final fold = painterOf(tester).geometry.fold;
      await gesture.up();
      await tester.pumpAndSettle();
      return fold;
    }

    final early = await foldAfter(115);
    final middle = await foldAfter(130);
    final far = await foldAfter(190);

    expect(early, isNot(closeTo(middle, 1e-9)));
    expect(middle, isNot(closeTo(far, 1e-9)));
    expect(early, lessThan(middle));
    expect(middle, lessThan(far));

    expect(far, greaterThan(early + (cap - resting) * 0.2));
    expect(far, lessThan(cap));

    expect(0.45 * 360 / 1.4142135623730951, closeTo(114.55, 1e-2));
    expect(early, lessThan(cap));
  });

  testWidgets('horizontal movement keeps influencing the fold throughout', (
    tester,
  ) async {
    await tester.pumpWidget(hosted(card()));
    await tester.pump();

    final sheet = sheetRect(tester);
    final topLeft = sheet.topLeft;
    final resting = painterOf(tester).geometry.fold;

    Future<double> foldAfter(Offset travel) async {
      await tester.pumpWidget(hosted(card()));
      await tester.pumpAndSettle();
      final origin = const Offset(280, 30);
      final gesture = await press(tester, topLeft + origin);
      await gesture.moveTo(topLeft + origin + travel);
      await tester.pump();
      final fold = painterOf(tester).geometry.fold;
      await gesture.up();
      await tester.pumpAndSettle();
      return fold;
    }

    for (final dy in [110.0, 150.0, 190.0]) {
      final none = await foldAfter(Offset(0, dy));
      final some = await foldAfter(Offset(-40, dy));
      final more = await foldAfter(Offset(-80, dy));
      final reason = 'at dy = $dy';
      expect(none, greaterThan(resting), reason: reason);
      expect(some, greaterThan(none), reason: '$reason: dx stopped folding');
      expect(more, greaterThan(some), reason: '$reason: dx stopped folding');

      expect(
        some - none,
        closeTo(more - some, 1e-6),
        reason: '$reason: dx changed the fold by a different amount',
      );
    }
  });

  testWidgets('every direction reaches the fold, and none is a special case', (
    tester,
  ) async {
    final folds = <String, double>{};
    final restings = <String, double>{};

    Future<void> drag(String name, Offset direction) async {
      await tester.pumpWidget(hosted(card()));
      await tester.pumpAndSettle();
      final sheet = sheetRect(tester);

      final span = SynapsePaper.foldTravelSpan(sheet.width);
      final across = span * 1.4142135623730951;
      final origin = sheet.center;
      restings[name] = painterOf(tester).geometry.fold;

      final gesture = await press(tester, origin);
      await gesture.moveTo(origin + direction * across);
      await tester.pump();
      folds[name] = painterOf(tester).geometry.fold;
      await gesture.up();
      await tester.pumpAndSettle();
    }

    await drag('down', const Offset(0, 1));
    await drag('left', const Offset(-1, 0));
    await drag('up', const Offset(0, -1));
    await drag('right', const Offset(1, 0));

    final sheet = sheetRect(tester);
    final cap = SynapsePaper.maxFold(sheet.width, sheet.height);

    expect(folds['down'], closeTo(cap, 1e-6));
    expect(folds['left'], closeTo(cap, 1e-6));

    expect(folds['up'], closeTo(restings['up']!, 1e-6));
    expect(folds['right'], closeTo(restings['right']!, 1e-6));

    await tester.pumpWidget(hosted(card()));
    await tester.pumpAndSettle();
    final sheet2 = sheetRect(tester);

    final span2 = SynapsePaper.foldTravelSpan(sheet2.width);
    final across2 = span2 * 1.4142135623730951;
    final origin2 = sheet2.center;
    final resting = painterOf(tester).geometry.fold;
    final gesture = await press(tester, origin2);
    await gesture.moveTo(origin2 + Offset(-across2 * 0.5, 0));
    await tester.pump();
    final half = painterOf(tester).geometry.fold;
    expect(half, greaterThan(resting));
    expect(half, closeTo((resting + cap) / 2, 1e-6));

    await gesture.moveTo(origin2 + Offset(0, -across2));
    await tester.pump();
    expect(
      painterOf(tester).geometry.fold,
      closeTo(resting, 1e-6),
      reason: 'an upward drag did not unfold the card',
    );

    await gesture.moveTo(origin2 + Offset(-across2, 0));
    await tester.pump();
    expect(painterOf(tester).geometry.fold, closeTo(cap, 1e-6));
    await gesture.moveTo(origin2 + Offset(across2, 0));
    await tester.pump();
    expect(
      painterOf(tester).geometry.fold,
      closeTo(resting, 1e-6),
      reason: 'a rightward drag did not unfold the card',
    );
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('the same drag folds the same, wherever on the card it began', (
    tester,
  ) async {
    await tester.pumpWidget(hosted(card()));
    await tester.pump();

    final sheet = sheetRect(tester).size;
    final resting = SynapsePaper.restingFold(sheet.height);
    final cap = SynapsePaper.maxFold(sheet.width, sheet.height);
    final span = SynapsePaper.foldTravelSpan(sheet.width);
    final across = span * 1.4142135623730951;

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

      final gesture = await press(tester, sheetRect(tester).topLeft + origin);
      await gesture.moveTo(
        sheetRect(tester).topLeft + origin + Offset(-across * 0.5, 0),
      );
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

    final origin = topLeft + Offset(size.width * 0.5, size.height * 0.6);
    final gesture = await press(tester, origin);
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

  testWidgets(
    'a tap still reaches the tile, and a press is still the gesture',
    (tester) async {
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
      expect(find.byKey(noteCardActionStripKey), findsNothing);
    },
  );

  testWidgets('a press that folds does not also fire the long press', (
    tester,
  ) async {
    var longPresses = 0;
    var deletes = 0;
    await tester.pumpWidget(
      hosted(
        card(
          onLongPress: () => longPresses++,
          onDelete: () => deletes++,
          onShare: () {},
        ),
      ),
    );
    await tester.pump();

    final sheet = sheetRect(tester);
    final span = SynapsePaper.foldTravelSpan(sheet.width);
    final across = span * 1.4142135623730951;
    final origin = sheet.center;

    final folded = await press(tester, origin);
    await folded.moveTo(origin + Offset(0, across * 0.5));
    await tester.pump();
    expect(painterOf(tester).geometry.isResting, isFalse);
    await folded.up();
    await tester.pumpAndSettle();
    expect(longPresses, 0, reason: 'a fold also fired the long press');
    expect(deletes, 0);
    expect(painterOf(tester).geometry.isResting, isTrue);

    final releasing = await press(tester, origin);
    await releasing.moveTo(origin + Offset(-across, 0));
    await tester.pump();
    final layout = NoteCardActionsLayout(
      width: sheet.width,
      actions: const [NoteCardAction.delete, NoteCardAction.share],
    );

    final circle = layout.circleOf(NoteCardAction.delete);
    await releasing.moveTo(
      Offset(
        sheet.topLeft.dx + circle.center.dx,
        sheet.topLeft.dy + sheet.height + SynapseSpacing.sm + circle.center.dy,
      ),
    );
    await tester.pump();
    await releasing.up();
    await tester.pumpAndSettle();
    expect(deletes, 1, reason: 'the release over Delete did not run it');
    expect(longPresses, 0, reason: 'the fold also fired the long press');

    final cancelled = await press(tester, origin);
    await cancelled.cancel();
    await tester.pumpAndSettle();
    expect(longPresses, 0, reason: 'a cancelled press fired the long press');
    expect(painterOf(tester).geometry.isResting, isTrue);
  });

  testWidgets('the list scrolls for an unarmed drag', (tester) async {
    await tester.pumpWidget(listOf(cardCount));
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

    final controller = scrollable.controller!;
    final landed = controller.offset;
    await tester.timedDrag(
      find.byType(ListView),
      const Offset(0, -160),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();
    expect(
      controller.offset,
      greaterThan(landed),
      reason: 'a slow drag without a recognised press did not scroll',
    );
    for (var i = 0; i < find.byType(NoteCard).evaluate().length; i++) {
      expect(
        painterAt(tester, i).geometry.isResting,
        isTrue,
        reason: 'card $i folded while the list was scrolling slowly',
      );
    }
  });

  testWidgets('the list scrolls for an unarmed drag and not for an armed one', (
    tester,
  ) async {
    await tester.pumpWidget(listOf(cardCount));
    await tester.pump();

    final controller = tester
        .widget<Scrollable>(find.byType(Scrollable))
        .controller!;

    controller.jumpTo(80);
    await tester.pump();
    final before = controller.offset;
    expect(before, greaterThan(0));

    final target = find.byType(NoteCard).at(1);
    Offset origin() {
      final rect = tester.getRect(
        find.descendant(of: target, matching: find.byKey(noteCardGestureKey)),
      );
      return rect.topLeft + Offset(rect.width / 2, rect.height / 2);
    }

    final plain = await tester.startGesture(origin());
    await tester.pump();
    for (var step = 0; step < 4; step++) {
      await plain.moveBy(const Offset(0, 40));
      await tester.pump();
    }
    expect(
      controller.offset,
      lessThan(before),
      reason: 'an unarmed downward drag did not scroll the list',
    );
    expect(
      painterOfCard(tester, target).geometry.isResting,
      isTrue,
      reason: 'an unarmed downward drag folded the card',
    );
    await plain.up();
    await tester.pumpAndSettle();

    controller.jumpTo(before);
    await tester.pump();
    final resting = painterOfCard(tester, target).geometry.fold;
    final gesture = await press(tester, origin());
    for (var step = 0; step < 4; step++) {
      await gesture.moveBy(const Offset(0, 40));
      await tester.pump();
      expect(
        controller.offset,
        closeTo(before, 1e-9),
        reason: 'the list scrolled under an armed fold, at step $step',
      );
    }
    expect(
      painterOfCard(tester, target).geometry.fold,
      greaterThan(resting),
      reason: 'the armed downward drag did not fold the card',
    );

    await gesture.moveBy(const Offset(0, 120));
    await tester.pump();
    expect(controller.offset, closeTo(before, 1e-9));
    await gesture.moveBy(const Offset(-120, 0));
    await tester.pump();
    expect(
      controller.offset,
      closeTo(before, 1e-9),
      reason: 'a leftward drag scrolled the list',
    );

    await gesture.up();
    await tester.pumpAndSettle();
    expect(controller.offset, closeTo(before, 1e-9));
  });

  testWidgets('an ineligible card does not fold at all', (tester) async {
    await tester.pumpWidget(hosted(card(foldEnabled: false)));
    await tester.pump();

    final sheet = sheetRect(tester);
    final origin = sheet.center;

    final gesture = await tester.startGesture(origin);
    await tester.pump(armHold);
    await gesture.moveTo(origin + const Offset(-240, 0));
    await tester.pump();
    await gesture.moveTo(origin + const Offset(0, 240));
    await tester.pump();
    await gesture.up();
    await tester.pump();

    expect(
      painterOf(tester).geometry.isResting,
      isTrue,
      reason: 'an ineligible card folded anyway',
    );
    expect(find.byKey(noteCardActionStripKey), findsNothing);
  });

  testWidgets('a rebuild mid-gesture does not strand the fold', (tester) async {
    await tester.pumpWidget(hosted(card()));
    await tester.pump();

    final sheet = sheetRect(tester);
    final span = SynapsePaper.foldTravelSpan(sheet.width);
    final across = span * 1.4142135623730951;
    final origin = sheet.center;

    final gesture = await press(tester, origin);
    await gesture.moveTo(origin + Offset(-across * 0.5, 0));
    await tester.pump();
    final half = painterOf(tester).geometry.fold;
    expect(painterOf(tester).geometry.isResting, isFalse);

    await tester.pumpWidget(hosted(card()));
    await tester.pump();
    expect(painterOf(tester).geometry.fold, closeTo(half, 1e-6));

    await gesture.moveTo(origin + Offset(-across, 0));
    await tester.pump();
    expect(
      painterOf(tester).geometry.fold,
      greaterThan(half),
      reason: 'the rebuild stranded the gesture at the old fold',
    );

    await gesture.up();
    await tester.pumpAndSettle();
    expect(painterOf(tester).geometry.isResting, isTrue);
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

    final sheet = sheetRect(tester);
    final gesture = await press(tester, sheet.center);
    await gesture.moveTo(
      sheet.topLeft + Offset(sheet.width * 0.2, sheet.height * 0.9),
    );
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
