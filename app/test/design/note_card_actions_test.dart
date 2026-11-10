library;

import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

import '../support/focus_stops.dart';
import '../support/strings.dart';

const double cardWidth = 360;

Widget hosted(Widget child, {List<Widget> below = const <Widget>[]}) =>
    MaterialApp(
      theme: SynapseTheme.light,
      home: Scaffold(body: ListView(children: [child, ...below])),
    );

Widget hostedWidth(double width, Widget child) => MaterialApp(
  theme: SynapseTheme.light,
  home: Scaffold(
    body: ListView(
      children: [
        Center(
          child: SizedBox(width: width, child: child),
        ),
      ],
    ),
  ),
);

Finder probeCard() => find.byKey(const ValueKey<String>('probe'));

List<Widget> fillers(int count) => [
  for (var index = 0; index < count; index++)
    NoteCard(key: ValueKey<String>('filler-$index'), title: 'Another note'),
];

NoteCard actionable({
  VoidCallback? onDelete,
  VoidCallback? onShare,
  VoidCallback? onTap,
}) => NoteCard(
  key: const ValueKey<String>('probe'),
  title: 'Front door code is 4417. The spare key is under the flowerpot.',
  subtitle: 'matched on keywords',
  onTap: onTap,
  onDelete: onDelete,
  onShare: onShare,
);

Rect sheetRect(WidgetTester tester) => tester.getRect(
  find.descendant(of: probeCard(), matching: find.byKey(noteCardGestureKey)),
);

NoteCardPaperPainter painterOf(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(of: probeCard(), matching: find.byType(CustomPaint)).first,
  );
  return paint.painter! as NoteCardPaperPainter;
}

double targetCentre(WidgetTester tester, NoteCardAction action) =>
    tester.getCenter(find.byKey(noteCardActionKey(action))).dx;

Offset circleCentre(WidgetTester tester, NoteCardAction action) {
  final sheet = sheetRect(tester);
  return NoteCardActionsLayout(
    width: sheet.width,
    actions: NoteCardAction.values,
    textDirection: TextDirection.ltr,
  ).circleOf(action).center;
}

Offset pointerFor(WidgetTester tester, NoteCardAction action) {
  final sheet = sheetRect(tester);
  final target = circleCentre(tester, action);
  return Offset(target.dx, sheet.height + SynapseSpacing.sm + target.dy);
}

Rect renderedCircle(WidgetTester tester, NoteCardAction action) =>
    tester.getRect(
      find.descendant(
        of: find.byKey(noteCardActionKey(action)),
        matching: find.byType(AnimatedContainer),
      ),
    );

Offset globalPoint(WidgetTester tester, Offset stripLocal) {
  final sheet = sheetRect(tester);
  return tester.getTopLeft(probeCard()) +
      Offset(stripLocal.dx, sheet.height + SynapseSpacing.sm + stripLocal.dy);
}

Future<TestGesture> dragToStrip(
  WidgetTester tester,
  Offset stripLocal, {
  PointerDeviceKind kind = PointerDeviceKind.touch,
}) async {
  final sheet = sheetRect(tester);
  final gesture = await tester.startGesture(
    sheet.topLeft + Offset(sheet.width / 2, sheet.height / 2),
    kind: kind,
  );
  await tester.pump(SynapseMotion.foldArm + const Duration(milliseconds: 40));
  await tester.pump();
  await gesture.moveTo(
    sheet.topLeft + Offset(sheet.width * 0.2, sheet.height / 2),
  );
  await tester.pump();
  await gesture.moveTo(globalPoint(tester, stripLocal));
  await tester.pump();
  return gesture;
}

Future<TestGesture> dragOnto(
  WidgetTester tester,
  NoteCardAction action, {
  PointerDeviceKind kind = PointerDeviceKind.touch,
}) => dragToStrip(tester, circleCentre(tester, action), kind: kind);

Set<NoteCardAction> activeActions(WidgetTester tester) => {
  for (final action in NoteCardAction.values)
    if (tester
        .widget<NoteCardActionTarget>(find.byKey(noteCardActionKey(action)))
        .active)
      action,
};

double labelOpacity(WidgetTester tester, NoteCardAction action) => tester
    .widget<AnimatedOpacity>(
      find.ancestor(
        of: find.text(action.labelIn(englishStrings)),
        matching: find.byType(AnimatedOpacity),
      ),
    )
    .opacity;

LongPressGestureRecognizer cardRecogniser(WidgetTester tester) {
  final detector = tester.widget<RawGestureDetector>(
    find.byKey(noteCardGestureKey),
  );
  final factory =
      detector.gestures[LongPressGestureRecognizer]!
          as GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>;
  final recogniser = factory.constructor();
  factory.initializer(recogniser);
  return recogniser;
}

void main() {
  group('the action layout', () {
    test('reserves one more slot than the app has actions', () {
      expect(
        NoteCardActionsLayout.slots,
        NoteCardAction.values.length + 1,
        reason: 'the reserved slot is Archive\'s, and it has gone missing',
      );
    });

    test('a third target still fits the narrowest card the app draws', () {
      const narrow = 168.0;
      final diameter = NoteCardActionsLayout.diameterFor(narrow);
      expect(
        diameter * NoteCardActionsLayout.slots +
            NoteCardActionsLayout.gap * (NoteCardActionsLayout.slots - 1),
        lessThanOrEqualTo(narrow),
        reason: 'a third target would overflow the card',
      );

      expect(
        NoteCardActionsLayout.diameterFor(cardWidth),
        SynapseSizing.controlLg,
      );
    });

    test(
      'the two targets sit 32 from the card edges, with the room between them',
      () {
        final layout = NoteCardActionsLayout(
          width: cardWidth,
          actions: NoteCardAction.values,
          textDirection: TextDirection.ltr,
        );
        final remove = layout.circleOf(NoteCardAction.delete);
        final send = layout.circleOf(NoteCardAction.share);

        expect(remove.width, layout.diameter);
        expect(remove.height, layout.diameter);
        expect(send.width, layout.diameter);
        expect(send.height, layout.diameter);

        expect(remove.left, closeTo(NoteCardActionsLayout.inset, 1e-9));
        expect(
          send.right,
          closeTo(cardWidth - NoteCardActionsLayout.inset, 1e-9),
        );
        expect(remove.right, lessThanOrEqualTo(send.left));

        expect(
          send.left - remove.right,
          closeTo(
            cardWidth - 2 * NoteCardActionsLayout.inset - 2 * layout.diameter,
            1e-9,
          ),
        );

        expect(remove.center.dy, closeTo(send.center.dy, 1e-9));
        expect(remove.center.dy, closeTo(layout.diameter / 2, 1e-9));
      },
    );

    test('a target is named only by a pointer inside its own circle', () {
      final layout = NoteCardActionsLayout(
        width: cardWidth,
        actions: NoteCardAction.values,
        textDirection: TextDirection.ltr,
      );
      final remove = layout.circleOf(NoteCardAction.delete);
      final send = layout.circleOf(NoteCardAction.share);

      expect(layout.targetAt(remove.center), NoteCardAction.delete);
      expect(layout.targetAt(send.center), NoteCardAction.share);

      expect(
        layout.targetAt(
          Offset(remove.left - SynapseSpacing.md, remove.center.dy),
        ),
        isNull,
      );
      expect(
        layout.targetAt(Offset(send.right + SynapseSpacing.md, send.center.dy)),
        isNull,
      );

      expect(
        layout.targetAt(
          Offset(remove.center.dx, remove.bottom + SynapseSpacing.md),
        ),
        isNull,
      );

      expect(
        layout.targetAt(
          Offset((remove.right + send.left) / 2, remove.center.dy),
        ),
        isNull,
      );

      expect(
        layout.targetAt(Offset(remove.center.dx, -SynapseSpacing.xs)),
        isNull,
      );
    });

    test('a pointer above the strip names no target', () {
      final layout = NoteCardActionsLayout(
        width: cardWidth,
        actions: NoteCardAction.values,
        textDirection: TextDirection.ltr,
      );
      final send = layout.circleOf(NoteCardAction.share);

      expect(layout.targetAt(Offset(send.center.dx, -1)), isNull);
      expect(layout.targetAt(send.center), NoteCardAction.share);
    });

    test('small movements across a target edge do not change the target', () {
      final layout = NoteCardActionsLayout(
        width: cardWidth,
        actions: NoteCardAction.values,
        textDirection: TextDirection.ltr,
      );
      final remove = layout.circleOf(NoteCardAction.delete);
      final send = layout.circleOf(NoteCardAction.share);
      final edge = remove.right;

      var current = layout.targetAt(Offset(edge - 1, remove.center.dy));
      expect(current, NoteCardAction.delete);
      final seen = <NoteCardAction?>{};
      for (var step = 0; step < 3; step++) {
        for (final dx in [edge + step, edge - step]) {
          current = layout.targetAt(
            Offset(dx, remove.center.dy),
            current: current,
          );
          seen.add(current);
        }
      }
      expect(seen, {
        NoteCardAction.delete,
      }, reason: 'the highlight flickered across the edge');

      expect(
        layout.targetAt(
          Offset(edge + NoteCardActionsLayout.hysteresis + 1, remove.center.dy),
          current: NoteCardAction.delete,
        ),
        isNull,
      );

      expect(
        layout.targetAt(
          Offset(send.left - 1, send.center.dy),
          current: NoteCardAction.share,
        ),
        NoteCardAction.share,
      );

      expect(
        layout.targetAt(send.center, current: NoteCardAction.delete),
        NoteCardAction.share,
      );
    });
  });

  group('the targets exist only under a drag', () {
    testWidgets('no target is in the tree at rest', (tester) async {
      await tester.pumpWidget(
        hosted(actionable(onDelete: () {}, onShare: () {})),
      );
      await tester.pump();

      for (final action in NoteCardAction.values) {
        expect(
          find.byKey(noteCardActionKey(action)),
          findsNothing,
          reason:
              '${action.labelIn(englishStrings)} exists before anything was dragged',
        );
      }
      for (final action in NoteCardAction.values) {
        expect(find.text(action.labelIn(englishStrings)), findsNothing);
      }
    });

    testWidgets('both targets are in the tree during a drag', (tester) async {
      await tester.pumpWidget(
        hosted(actionable(onDelete: () {}, onShare: () {})),
      );
      await tester.pump();

      final gesture = await dragOnto(tester, NoteCardAction.delete);
      for (final action in NoteCardAction.values) {
        expect(find.byKey(noteCardActionKey(action)), findsOneWidget);
      }
      await gesture.up();
      await tester.pumpAndSettle();

      for (final action in NoteCardAction.values) {
        expect(find.byKey(noteCardActionKey(action)), findsNothing);
      }
    });

    testWidgets('a card with no actions reveals nothing as it folds', (
      tester,
    ) async {
      await tester.pumpWidget(
        hosted(
          const NoteCard(key: ValueKey<String>('probe'), title: 'A source'),
        ),
      );
      await tester.pump();

      final before = tester.getSize(probeCard());
      final gesture = await dragOnto(tester, NoteCardAction.delete);
      await tester.pumpAndSettle();
      expect(
        tester.getSize(probeCard()).height,
        before.height,
        reason: 'a card with no actions reserved space for them anyway',
      );
      await gesture.up();
      await tester.pumpAndSettle();
    });
  });

  group('the targeted action is the only one highlighted', () {
    testWidgets('the highlight and its label follow the pointer', (
      tester,
    ) async {
      await tester.pumpWidget(
        hosted(actionable(onDelete: () {}, onShare: () {})),
      );
      await tester.pump();

      final gesture = await dragOnto(tester, NoteCardAction.delete);
      await tester.pump(SynapseMotion.highlight);

      NoteCardActionTarget targetOf(NoteCardAction action) => tester
          .widget<NoteCardActionTarget>(find.byKey(noteCardActionKey(action)));

      expect(targetOf(NoteCardAction.delete).active, isTrue);
      expect(targetOf(NoteCardAction.share).active, isFalse);

      final delete = tester.getRect(
        find.byKey(noteCardActionKey(NoteCardAction.delete)),
      );
      final share = tester.getRect(
        find.byKey(noteCardActionKey(NoteCardAction.share)),
      );
      final label = tester.getRect(find.text('Delete'));

      expect(labelOpacity(tester, NoteCardAction.delete), 1.0);
      expect(labelOpacity(tester, NoteCardAction.share), 0.0);

      expect(label.center.dx, closeTo(delete.center.dx, 1e-9));
      expect(label.top, greaterThanOrEqualTo(delete.top));
      expect(label.center.dx, isNot(closeTo(share.center.dx, 1e-9)));

      await gesture.moveTo(
        tester.getTopLeft(probeCard()) +
            pointerFor(tester, NoteCardAction.share),
      );
      await tester.pump(SynapseMotion.highlight);

      expect(targetOf(NoteCardAction.delete).active, isFalse);
      expect(targetOf(NoteCardAction.share).active, isTrue);
      expect(labelOpacity(tester, NoteCardAction.delete), 0.0);
      expect(labelOpacity(tester, NoteCardAction.share), 1.0);
      expect(
        tester.getRect(find.text('Share')).center.dx,
        closeTo(
          tester
              .getRect(find.byKey(noteCardActionKey(NoteCardAction.share)))
              .center
              .dx,
          1e-9,
        ),
      );

      await gesture.up();
      await tester.pumpAndSettle();
    });
  });

  group('a target is lit only while the pointer is over it', () {
    Rect circleOf(WidgetTester tester, NoteCardAction action) =>
        NoteCardActionsLayout(
          width: sheetRect(tester).width,
          actions: NoteCardAction.values,
          textDirection: TextDirection.ltr,
        ).circleOf(action);

    testWidgets('crossing the card lights nothing, and the fold still tracks', (
      tester,
    ) async {
      await tester.pumpWidget(
        hosted(actionable(onDelete: () {}, onShare: () {})),
      );
      await tester.pump();

      final sheet = sheetRect(tester);
      final gesture = await tester.startGesture(sheet.center);

      await tester.pump(
        SynapseMotion.foldArm + const Duration(milliseconds: 40),
      );
      await tester.pump();

      for (final fraction in [0.8, 0.5, 0.2]) {
        await gesture.moveTo(
          sheet.topLeft + Offset(sheet.width * fraction, sheet.height * 0.6),
        );
        await tester.pump(SynapseMotion.highlight);
        expect(
          activeActions(tester),
          isEmpty,
          reason: 'a target lit at $fraction of the card',
        );
      }

      expect(painterOf(tester).geometry.isResting, isFalse);
      expect(labelOpacity(tester, NoteCardAction.delete), 0.0);
      expect(labelOpacity(tester, NoteCardAction.share), 0.0);

      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('a pointer beside the circle lights nothing, and entering it '
        'lights that target alone', (tester) async {
      await tester.pumpWidget(
        hosted(actionable(onDelete: () {}, onShare: () {})),
      );
      await tester.pump();

      final remove = circleOf(tester, NoteCardAction.delete);

      final gesture = await dragToStrip(
        tester,
        Offset(remove.left - 1, remove.center.dy),
      );
      await tester.pump(SynapseMotion.highlight);

      expect(activeActions(tester), isEmpty);
      expect(labelOpacity(tester, NoteCardAction.delete), 0.0);

      expect(find.byKey(noteCardActionStripKey), findsOneWidget);

      await gesture.moveTo(
        tester.getTopLeft(probeCard()) +
            pointerFor(tester, NoteCardAction.delete),
      );
      await tester.pump(SynapseMotion.highlight);
      expect(activeActions(tester), {NoteCardAction.delete});
      expect(labelOpacity(tester, NoteCardAction.delete), 1.0);
      expect(labelOpacity(tester, NoteCardAction.share), 0.0);

      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('the fold entering the action area activates neither action', (
      tester,
    ) async {
      await tester.pumpWidget(
        hosted(actionable(onDelete: () {}, onShare: () {})),
      );
      await tester.pump();

      final sheet = sheetRect(tester);
      final gesture = await tester.startGesture(sheet.center);
      await tester.pump(
        SynapseMotion.foldArm + const Duration(milliseconds: 40),
      );
      await tester.pump();
      await gesture.moveTo(
        sheet.topLeft + Offset(sheet.width * 0.2, sheet.height / 2),
      );
      await tester.pump();

      final remove = circleOf(tester, NoteCardAction.delete);
      final send = circleOf(tester, NoteCardAction.share);
      final gapX = (remove.right + send.left) / 2;
      await gesture.moveTo(
        globalPoint(tester, Offset(gapX, remove.bottom + SynapseSpacing.xxl)),
      );
      await tester.pump(SynapseMotion.highlight);

      expect(
        painterOf(tester).geometry.foldedCorner.dy,
        greaterThan(sheet.height),
        reason: 'the fold did not extend into the action area',
      );
      expect(
        activeActions(tester),
        isEmpty,
        reason: 'the fold entering the action area activated an action',
      );
      expect(labelOpacity(tester, NoteCardAction.delete), 0.0);
      expect(labelOpacity(tester, NoteCardAction.share), 0.0);

      await gesture.moveTo(
        globalPoint(tester, circleOf(tester, NoteCardAction.share).center),
      );
      await tester.pump(SynapseMotion.highlight);
      expect(activeActions(tester), {NoteCardAction.share});

      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets(
      'leaving every bound clears both, and the fold keeps tracking',
      (tester) async {
        await tester.pumpWidget(
          hosted(actionable(onDelete: () {}, onShare: () {})),
        );
        await tester.pump();

        final gesture = await dragOnto(tester, NoteCardAction.delete);
        await tester.pump(SynapseMotion.highlight);
        expect(activeActions(tester), {NoteCardAction.delete});
        final folded = painterOf(tester).geometry.foldedCorner;

        final remove = circleOf(tester, NoteCardAction.delete);
        final send = circleOf(tester, NoteCardAction.share);
        await gesture.moveTo(
          globalPoint(
            tester,
            Offset((remove.right + send.left) / 2, remove.center.dy),
          ),
        );
        await tester.pump(SynapseMotion.highlight);

        expect(
          activeActions(tester),
          isEmpty,
          reason: 'a target kept its highlight off its button',
        );
        expect(labelOpacity(tester, NoteCardAction.delete), 0.0);
        expect(labelOpacity(tester, NoteCardAction.share), 0.0);

        expect(
          (painterOf(tester).geometry.foldedCorner - folded).distance,
          greaterThan(1e-9),
          reason: 'clearing the target stopped the fold',
        );
        expect(painterOf(tester).geometry.isResting, isFalse);

        await gesture.up();
        await tester.pumpAndSettle();
        expect(painterOf(tester).geometry.isResting, isTrue);
      },
    );

    testWidgets('a direct move between the two targets transfers without both '
        'being lit', (tester) async {
      await tester.pumpWidget(
        hosted(actionable(onDelete: () {}, onShare: () {})),
      );
      await tester.pump();

      final gesture = await dragOnto(tester, NoteCardAction.delete);
      await tester.pump(SynapseMotion.highlight);
      expect(activeActions(tester), {NoteCardAction.delete});

      await gesture.moveTo(
        globalPoint(tester, circleOf(tester, NoteCardAction.share).center),
      );
      await tester.pump(SynapseMotion.highlight);

      expect(activeActions(tester), {NoteCardAction.share});
      expect(labelOpacity(tester, NoteCardAction.delete), 0.0);
      expect(labelOpacity(tester, NoteCardAction.share), 1.0);

      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('a release outside every bound cancels and restores the card', (
      tester,
    ) async {
      var fired = 0;
      await tester.pumpWidget(
        hosted(actionable(onDelete: () => fired++, onShare: () => fired++)),
      );
      await tester.pump();

      final resting = sheetRect(tester);
      final remove = circleOf(tester, NoteCardAction.delete);
      final gesture = await dragToStrip(
        tester,
        Offset(remove.left - SynapseSpacing.md, remove.center.dy),
      );
      await tester.pump(SynapseMotion.highlight);
      expect(activeActions(tester), isEmpty);

      await gesture.up();
      await tester.pumpAndSettle();

      expect(fired, 0, reason: 'a release off every button ran an action');
      expect(sheetRect(tester), resting);
      expect(find.byKey(noteCardActionStripKey), findsNothing);
      expect(painterOf(tester).geometry.isResting, isTrue);
    });

    testWidgets('the region follows the button, at two card widths', (
      tester,
    ) async {
      for (final width in const [168.0, cardWidth]) {
        var deletes = 0;
        await tester.pumpWidget(
          hostedWidth(
            width,
            actionable(onDelete: () => deletes++, onShare: () {}),
          ),
        );
        await tester.pump();

        final sheet = sheetRect(tester);
        expect(
          sheet.width,
          width,
          reason: 'the host did not give the card the width under test',
        );

        final gesture = await dragOnto(tester, NoteCardAction.delete);
        await tester.pump(SynapseMotion.highlight);

        final painted = renderedCircle(tester, NoteCardAction.delete);
        final declared = circleOf(tester, NoteCardAction.delete);
        expect(painted.width, closeTo(declared.width, 1e-9));
        expect(painted.height, closeTo(declared.height, 1e-9));
        expect(
          painted.center.dx,
          closeTo(sheet.left + declared.center.dx, 1e-9),
        );
        expect(
          painted.center.dy,
          closeTo(
            sheet.top + sheet.height + SynapseSpacing.sm + declared.center.dy,
            1e-9,
          ),
        );
        expect(activeActions(tester), {NoteCardAction.delete});

        await gesture.moveTo(
          Offset(
            painted.left - NoteCardActionsLayout.hysteresis - 1,
            painted.center.dy,
          ),
        );
        await tester.pump(SynapseMotion.highlight);
        expect(
          activeActions(tester),
          isEmpty,
          reason: 'a target lit at $width wide, beside its button',
        );

        await gesture.moveTo(
          Offset(
            painted.center.dx,
            painted.bottom + NoteCardActionsLayout.hysteresis + 1,
          ),
        );
        await tester.pump(SynapseMotion.highlight);
        expect(
          activeActions(tester),
          isEmpty,
          reason: 'a target lit at $width wide, below its button',
        );

        await gesture.up();
        await tester.pumpAndSettle();
        expect(deletes, 0);
      }
    });
  });

  group('the card stays still in the list', () {
    testWidgets(
      'the sheet does not move while the action area takes its room',
      (tester) async {
        await tester.pumpWidget(
          hosted(
            actionable(onDelete: () {}, onShare: () {}),
            below: fillers(3),
          ),
        );
        await tester.pump();

        final restingSheet = sheetRect(tester);
        final restingCard = tester.getTopLeft(probeCard());
        final restingHeight = tester.getSize(probeCard()).height;

        final gesture = await dragOnto(tester, NoteCardAction.delete);
        await tester.pumpAndSettle();

        expect(sheetRect(tester), restingSheet);
        expect(tester.getTopLeft(probeCard()), restingCard);

        final strip = tester.getSize(find.byKey(noteCardActionStripKey));
        expect(strip.width, sheetRect(tester).width);
        expect(strip.height, greaterThan(SynapseSizing.controlLg));
        expect(
          tester.getSize(probeCard()).height,
          restingHeight + strip.height + SynapseSpacing.sm,
        );

        expect(
          tester.getRect(find.byKey(noteCardActionStripKey)).bottom,
          lessThanOrEqualTo(tester.getRect(probeCard()).bottom + 1e-9),
        );
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('filler-0'))).dy,
          greaterThanOrEqualTo(restingCard.dy + restingHeight),
        );

        await gesture.up();
        await tester.pumpAndSettle();

        expect(sheetRect(tester), restingSheet);
        expect(tester.getSize(probeCard()).height, restingHeight);
        expect(painterOf(tester).geometry.isResting, isTrue);
      },
    );
  });

  group('what a screen reader hears', () {
    Set<String?> announcedActions(WidgetTester tester) => {
      for (final id
          in tester
                  .getSemantics(probeCard())
                  .getSemanticsData()
                  .customSemanticsActionIds ??
              const <int>[])
        CustomSemanticsAction.getAction(id)!.label,
    };

    testWidgets('at rest the card is one stop that can delete and share', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        hosted(actionable(onTap: () {}, onDelete: () {}, onShare: () {})),
      );
      await tester.pump();

      final data = tester.getSemantics(probeCard()).getSemanticsData();

      expect(data.label, contains('Front door code is 4417.'));
      expect(data.label, contains('matched on keywords'));
      expect(tapTargetsInside(probeCard()), 1);
      expect(data.hasAction(SemanticsAction.tap), isTrue);

      expect(
        announcedActions(tester),
        containsAll(<String>['Delete', 'Share']),
      );

      expect(data.value, isEmpty);
      handle.dispose();
    });

    testWidgets(
      'mid-drag the value names the target, and the label does not change',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          hosted(actionable(onDelete: () {}, onShare: () {})),
        );
        await tester.pump();
        final before = tester.getSemantics(probeCard()).getSemanticsData();

        final gesture = await dragOnto(tester, NoteCardAction.delete);
        await tester.pump(SynapseMotion.highlight);

        final onDelete = tester.getSemantics(probeCard()).getSemanticsData();
        expect(onDelete.label, before.label);
        expect(onDelete.value, 'Delete');
        expect(tapTargetsInside(probeCard()), 1);

        await gesture.moveTo(
          tester.getTopLeft(probeCard()) +
              pointerFor(tester, NoteCardAction.share),
        );
        await tester.pump(SynapseMotion.highlight);
        expect(
          tester.getSemantics(probeCard()).getSemanticsData().value,
          'Share',
        );
        expect(
          tester.getSemantics(probeCard()).getSemanticsData().label,
          before.label,
        );

        await gesture.up();
        await tester.pumpAndSettle();
        final after = tester.getSemantics(probeCard()).getSemanticsData();
        expect(after.value, isEmpty);
        expect(after.label, before.label);
        handle.dispose();
      },
    );

    testWidgets('the announced actions run the callbacks, without a drag', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var deletes = 0;
      var shares = 0;
      await tester.pumpWidget(
        hosted(actionable(onDelete: () => deletes++, onShare: () => shares++)),
      );
      await tester.pump();

      final ids = <String?, int>{
        for (final id
            in tester
                    .getSemantics(probeCard())
                    .getSemanticsData()
                    .customSemanticsActionIds ??
                const <int>[])
          CustomSemanticsAction.getAction(id)!.label: id,
      };

      void invoke(String label) {
        final node = tester.getSemantics(probeCard());
        node.owner!.performAction(
          node.id,
          SemanticsAction.customAction,
          ids[label],
        );
      }

      invoke('Share');
      await tester.pump();
      expect(shares, 1);
      expect(deletes, 0, reason: 'sharing deleted the note');

      invoke('Delete');
      await tester.pump();
      expect(deletes, 1);

      expect(find.byKey(noteCardActionStripKey), findsNothing);
      expect(painterOf(tester).geometry.isResting, isTrue);
      handle.dispose();
    });
  });

  group('a release resolves one action, exactly once', () {
    testWidgets('repeated release events fire Delete once', (tester) async {
      var deletes = 0;
      await tester.pumpWidget(
        hosted(actionable(onDelete: () => deletes++, onShare: () {})),
      );
      await tester.pump();

      final gesture = await dragOnto(tester, NoteCardAction.delete);
      await gesture.up();
      await tester.pump();

      final detector = cardRecogniser(tester);
      detector.onLongPressEnd!(LongPressEndDetails());
      detector.onLongPressCancel!();
      detector.onLongPressEnd!(LongPressEndDetails());
      await tester.pump();

      await tester.pumpWidget(
        hosted(actionable(onDelete: () => deletes++, onShare: () {})),
      );
      await tester.pump();
      cardRecogniser(tester).onLongPressEnd!(LongPressEndDetails());
      await tester.pump();

      expect(deletes, 1, reason: 'the deletion flow ran more than once');
    });

    testWidgets('repeated release events fire Share once', (tester) async {
      var shares = 0;
      await tester.pumpWidget(
        hosted(actionable(onDelete: () {}, onShare: () => shares++)),
      );
      await tester.pump();

      final gesture = await dragOnto(tester, NoteCardAction.share);
      await gesture.up();
      await tester.pump();
      final detector = cardRecogniser(tester);
      detector.onLongPressEnd!(LongPressEndDetails());
      detector.onLongPressCancel!();
      await tester.pump();

      expect(shares, 1, reason: 'the share sheet was asked for twice');
    });

    testWidgets('a release on the card runs neither action', (tester) async {
      var fired = 0;
      await tester.pumpWidget(
        hosted(actionable(onDelete: () => fired++, onShare: () => fired++)),
      );
      await tester.pump();

      final sheet = sheetRect(tester);
      final gesture = await tester.startGesture(
        sheet.topLeft + Offset(sheet.width * 0.8, sheet.height * 0.4),
      );

      await tester.pump(
        SynapseMotion.foldArm + const Duration(milliseconds: 40),
      );
      await tester.pump();
      await gesture.moveTo(
        sheet.topLeft + Offset(sheet.width * 0.2, sheet.height * 0.6),
      );
      await tester.pump();

      expect(find.byKey(noteCardActionStripKey), findsOneWidget);
      await gesture.up();
      await tester.pumpAndSettle();

      expect(fired, 0);
      expect(painterOf(tester).geometry.isResting, isTrue);
    });

    testWidgets('a second drag after a release fires again', (tester) async {
      var shares = 0;
      await tester.pumpWidget(
        hosted(actionable(onDelete: () {}, onShare: () => shares++)),
      );
      await tester.pump();

      for (var run = 0; run < 2; run++) {
        final gesture = await dragOnto(tester, NoteCardAction.share);
        await gesture.up();
        await tester.pumpAndSettle();
      }

      expect(shares, 2);
    });

    testWidgets('a mouse drag targets and dispatches like a touch', (
      tester,
    ) async {
      var deletes = 0;
      await tester.pumpWidget(
        hosted(actionable(onDelete: () => deletes++, onShare: () {})),
      );
      await tester.pump();

      final gesture = await dragOnto(
        tester,
        NoteCardAction.delete,
        kind: PointerDeviceKind.mouse,
      );
      expect(
        tester
            .widget<NoteCardActionTarget>(
              find.byKey(noteCardActionKey(NoteCardAction.delete)),
            )
            .active,
        isTrue,
      );
      await gesture.up();
      await tester.pumpAndSettle();

      expect(deletes, 1);
    });
  });
}
