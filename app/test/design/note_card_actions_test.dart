library;

import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

import '../support/focus_stops.dart';

const double cardWidth = 360;

Widget hosted(Widget child, {List<Widget> below = const <Widget>[]}) =>
    MaterialApp(
      theme: SynapseTheme.light,
      home: Scaffold(body: ListView(children: [child, ...below])),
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

Offset pointerFor(WidgetTester tester, NoteCardAction action) {
  final sheet = sheetRect(tester);
  final layout = NoteCardActionsLayout(
    width: sheet.width,
    actions: NoteCardAction.values,
  );
  final band = layout.regionOf(action);
  return Offset((band.start + band.end) / 2, sheet.height + SynapseSpacing.sm);
}

Future<TestGesture> dragOnto(
  WidgetTester tester,
  NoteCardAction action, {
  PointerDeviceKind kind = PointerDeviceKind.touch,
}) async {
  final sheet = sheetRect(tester);
  final gesture = await tester.startGesture(
    sheet.topLeft + Offset(sheet.width / 2, sheet.height / 2),
    kind: kind,
  );
  await tester.pump();

  await gesture.moveTo(
    sheet.topLeft + Offset(sheet.width * 0.2, sheet.height / 2),
  );
  await tester.pump();
  final target = tester.getTopLeft(probeCard()) + pointerFor(tester, action);
  await gesture.moveTo(target);
  await tester.pump();
  return gesture;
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
      'the two targets sit in the card, evenly, either side of its middle',
      () {
        final layout = NoteCardActionsLayout(
          width: cardWidth,
          actions: NoteCardAction.values,
        );
        final remove = layout.circleOf(NoteCardAction.delete);
        final send = layout.circleOf(NoteCardAction.share);

        expect(remove.width, layout.diameter);
        expect(remove.height, layout.diameter);

        expect(remove.right, lessThanOrEqualTo(send.left));
        expect(send.right, lessThanOrEqualTo(cardWidth));
        expect(remove.left, greaterThanOrEqualTo(0));

        expect(
          send.left - remove.right,
          closeTo(NoteCardActionsLayout.gap, 1e-9),
        );
        expect(remove.left, closeTo(cardWidth - send.right, 1e-9));
        expect(
          (remove.center.dx + send.center.dx) / 2,
          closeTo(cardWidth / 2, 1e-9),
        );
      },
    );

    test(
      'the hit regions tile the strip, meeting at the targets\' midpoint',
      () {
        final layout = NoteCardActionsLayout(
          width: cardWidth,
          actions: NoteCardAction.values,
        );
        final remove = layout.regionOf(NoteCardAction.delete);
        final send = layout.regionOf(NoteCardAction.share);
        final midpoint =
            (layout.circleOf(NoteCardAction.delete).center.dx +
                layout.circleOf(NoteCardAction.share).center.dx) /
            2;

        expect(remove.start, 0);
        expect(send.end, cardWidth);
        expect(remove.end, closeTo(midpoint, 1e-9));
        expect(send.start, closeTo(midpoint, 1e-9));
      },
    );

    test('a pointer above the strip names no target', () {
      final layout = NoteCardActionsLayout(
        width: cardWidth,
        actions: NoteCardAction.values,
      );

      expect(layout.targetAt(const Offset(300, -1)), isNull);
      expect(layout.targetAt(const Offset(300, 0)), NoteCardAction.share);
    });

    test('small movements across a boundary do not change the target', () {
      final layout = NoteCardActionsLayout(
        width: cardWidth,
        actions: NoteCardAction.values,
      );
      final boundary = layout.regionOf(NoteCardAction.delete).end;

      var current = layout.targetAt(Offset(boundary - 1, 0));
      expect(current, NoteCardAction.delete);
      final seen = <NoteCardAction?>{};
      for (var step = 0; step < 3; step++) {
        for (final dx in [boundary + step, boundary - step]) {
          current = layout.targetAt(Offset(dx, 0), current: current);
          seen.add(current);
        }
      }
      expect(seen, {
        NoteCardAction.delete,
      }, reason: 'the highlight flickered across the boundary');

      expect(
        layout.targetAt(
          Offset(boundary + NoteCardActionsLayout.hysteresis + 1, 0),
          current: NoteCardAction.delete,
        ),
        NoteCardAction.share,
      );

      expect(
        layout.targetAt(Offset(boundary - 1, 0), current: NoteCardAction.share),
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
          reason: '${action.label} exists before anything was dragged',
        );
      }
      for (final action in NoteCardAction.values) {
        expect(find.text(action.label), findsNothing);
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

      double labelOpacity(String text) => tester
          .widget<AnimatedOpacity>(
            find.ancestor(
              of: find.text(text),
              matching: find.byType(AnimatedOpacity),
            ),
          )
          .opacity;
      expect(labelOpacity('Delete'), 1.0);
      expect(labelOpacity('Share'), 0.0);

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
      expect(labelOpacity('Delete'), 0.0);
      expect(labelOpacity('Share'), 1.0);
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

      final detector = tester.widget<GestureDetector>(
        find.byKey(noteCardGestureKey),
      );
      detector.onHorizontalDragEnd!(DragEndDetails());
      detector.onHorizontalDragCancel!();
      detector.onHorizontalDragEnd!(DragEndDetails());
      await tester.pump();

      await tester.pumpWidget(
        hosted(actionable(onDelete: () => deletes++, onShare: () {})),
      );
      await tester.pump();
      detector.onHorizontalDragEnd!(DragEndDetails());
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
      final detector = tester.widget<GestureDetector>(
        find.byKey(noteCardGestureKey),
      );
      detector.onHorizontalDragEnd!(DragEndDetails());
      detector.onHorizontalDragCancel!();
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
