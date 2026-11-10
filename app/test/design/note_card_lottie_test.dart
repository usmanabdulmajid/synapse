library;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:synapse_app/design/design.dart';

const double cardWidth = 360;

const Key probeKey = ValueKey<String>('probe');

Widget hosted(Widget child) => MaterialApp(
  theme: SynapseTheme.light,
  home: Scaffold(body: ListView(children: [child])),
);

NoteCard actionable({VoidCallback? onDelete, VoidCallback? onShare}) =>
    NoteCard(
      key: probeKey,
      title: 'Front door code is 4417. The spare key is under the flowerpot.',
      subtitle: 'matched on keywords',
      onDelete: onDelete ?? () {},
      onShare: onShare ?? () {},
    );

Finder probeCard() => find.byKey(probeKey);

Rect sheetRect(WidgetTester tester) => tester.getRect(
  find.descendant(of: probeCard(), matching: find.byKey(noteCardGestureKey)),
);

Offset circleCentre(WidgetTester tester, NoteCardAction action) =>
    NoteCardActionsLayout(
      width: sheetRect(tester).width,
      actions: NoteCardAction.values,
      textDirection: TextDirection.ltr,
    ).circleOf(action).center;

Offset pointerFor(WidgetTester tester, NoteCardAction action) {
  final sheet = sheetRect(tester);
  final target = circleCentre(tester, action);
  return Offset(target.dx, sheet.height + SynapseSpacing.sm + target.dy);
}

Offset globalPoint(WidgetTester tester, Offset stripLocal) {
  final sheet = sheetRect(tester);
  return tester.getTopLeft(probeCard()) +
      Offset(stripLocal.dx, sheet.height + SynapseSpacing.sm + stripLocal.dy);
}

Future<TestGesture> dragOnto(WidgetTester tester, NoteCardAction action) async {
  final sheet = sheetRect(tester);
  final gesture = await tester.startGesture(
    sheet.topLeft + Offset(sheet.width / 2, sheet.height / 2),
  );
  await tester.pump(SynapseMotion.foldArm + const Duration(milliseconds: 40));
  await tester.pump();
  await gesture.moveTo(
    sheet.topLeft + Offset(sheet.width * 0.2, sheet.height / 2),
  );
  await tester.pump();
  await gesture.moveTo(globalPoint(tester, circleCentre(tester, action)));
  await tester.pump();
  return gesture;
}

Finder animationIn(NoteCardAction action) => find.descendant(
  of: find.byKey(noteCardActionKey(action)),
  matching: find.byType(Lottie),
);

Finder glyphIn(NoteCardAction action) => find.descendant(
  of: find.byKey(noteCardActionKey(action)),
  matching: find.byType(Icon),
);

AnimationController playbackOf(WidgetTester tester, NoteCardAction action) =>
    tester.widget<Lottie>(animationIn(action)).controller!
        as AnimationController;

Future<void> settleActivation(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
}

void main() {
  group('the active target plays its own animation', () {
    testWidgets('Delete draws the trash composition and Share draws none', (
      tester,
    ) async {
      await tester.pumpWidget(hosted(actionable(onDelete: () {})));
      final gesture = await dragOnto(tester, NoteCardAction.delete);
      await settleActivation(tester);

      expect(animationIn(NoteCardAction.delete), findsOneWidget);
      expect(animationIn(NoteCardAction.share), findsNothing);
      expect(
        find.byType(Lottie),
        findsOneWidget,
        reason: 'both actions are animating at once',
      );

      expect(glyphIn(NoteCardAction.delete), findsNothing);

      final lottie = tester.widget<Lottie>(animationIn(NoteCardAction.delete));
      expect(
        lottie.composition,
        isNotNull,
        reason: 'the composition did not decode, so this is a placeholder',
      );
      expect(lottie.composition!.duration, const Duration(milliseconds: 1000));

      expect(lottie.repeat, isFalse);
      expect(lottie.animate, isFalse);
      expect(find.byType(ErrorWidget), findsNothing);
      expect(
        (tester
                    .widget<LottieBuilder>(
                      find.descendant(
                        of: find.byKey(
                          noteCardActionKey(NoteCardAction.delete),
                        ),
                        matching: find.byType(LottieBuilder),
                      ),
                    )
                    .lottie
                as AssetLottie)
            .assetName,
        NoteCardAction.delete.artwork.asset,
      );

      await gesture.up();
      await tester.pump();
    });

    testWidgets('Share draws the share composition and Delete draws none', (
      tester,
    ) async {
      await tester.pumpWidget(hosted(actionable(onShare: () {})));
      final gesture = await dragOnto(tester, NoteCardAction.share);
      await settleActivation(tester);

      expect(animationIn(NoteCardAction.share), findsOneWidget);
      expect(animationIn(NoteCardAction.delete), findsNothing);
      final lottie = tester.widget<Lottie>(animationIn(NoteCardAction.share));
      expect(lottie.composition, isNotNull);
      expect(lottie.composition!.duration, const Duration(milliseconds: 1350));
      expect(
        (tester
                    .widget<LottieBuilder>(
                      find.descendant(
                        of: find.byKey(noteCardActionKey(NoteCardAction.share)),
                        matching: find.byType(LottieBuilder),
                      ),
                    )
                    .lottie
                as AssetLottie)
            .assetName,
        NoteCardAction.share.artwork.asset,
      );

      await gesture.up();
      await tester.pump();
    });

    testWidgets('nothing animates before the pointer enters a region', (
      tester,
    ) async {
      await tester.pumpWidget(
        hosted(actionable(onDelete: () {}, onShare: () {})),
      );
      expect(find.byType(Lottie), findsNothing);

      final sheet = sheetRect(tester);
      final gesture = await tester.startGesture(
        sheet.topLeft + Offset(sheet.width / 2, sheet.height / 2),
      );
      await tester.pump(
        SynapseMotion.foldArm + const Duration(milliseconds: 40),
      );
      await gesture.moveTo(
        sheet.topLeft + Offset(sheet.width * 0.3, sheet.height / 2),
      );
      await tester.pump();
      await settleActivation(tester);
      expect(find.byType(Lottie), findsNothing);

      expect(glyphIn(NoteCardAction.delete), findsOneWidget);
      expect(glyphIn(NoteCardAction.share), findsOneWidget);

      await gesture.up();
      await tester.pump();
    });

    testWidgets('moving between the targets switches which one animates', (
      tester,
    ) async {
      await tester.pumpWidget(
        hosted(actionable(onDelete: () {}, onShare: () {})),
      );
      final gesture = await dragOnto(tester, NoteCardAction.delete);
      await settleActivation(tester);
      expect(animationIn(NoteCardAction.delete), findsOneWidget);

      await gesture.moveTo(
        globalPoint(tester, circleCentre(tester, NoteCardAction.share)),
      );
      await settleActivation(tester);
      expect(animationIn(NoteCardAction.share), findsOneWidget);
      expect(animationIn(NoteCardAction.delete), findsNothing);
      expect(glyphIn(NoteCardAction.delete), findsOneWidget);
      expect(find.byType(Lottie), findsOneWidget);

      await gesture.up();
      await tester.pump();
    });

    testWidgets('leaving restores the glyph, and re-entering replays', (
      tester,
    ) async {
      await tester.pumpWidget(hosted(actionable(onDelete: () {})));
      final gesture = await dragOnto(tester, NoteCardAction.delete);
      await settleActivation(tester);
      await tester.pump(const Duration(milliseconds: 200));
      final first = playbackOf(tester, NoteCardAction.delete);
      expect(first.value, greaterThan(0));

      await gesture.moveTo(globalPoint(tester, Offset(0, -40)));
      await tester.pump();
      expect(animationIn(NoteCardAction.delete), findsNothing);
      expect(glyphIn(NoteCardAction.delete), findsOneWidget);
      expect(
        first.isAnimating,
        isFalse,
        reason: 'the animation is still running while its action is inactive',
      );

      await gesture.moveTo(
        globalPoint(tester, circleCentre(tester, NoteCardAction.delete)),
      );
      await settleActivation(tester);
      final replayed = playbackOf(tester, NoteCardAction.delete);
      expect(
        identical(replayed, first),
        isFalse,
        reason: 'the same controller was reused, so this did not replay',
      );
      expect(replayed.value, 0, reason: 'the replay did not start at frame 0');
      expect(replayed.status, AnimationStatus.forward);

      await gesture.up();
      await tester.pump();
    });
  });

  group('playback across pointer moves', () {
    testWidgets('staying inside one region never restarts the pass', (
      tester,
    ) async {
      await tester.pumpWidget(hosted(actionable(onDelete: () {})));
      final gesture = await dragOnto(tester, NoteCardAction.delete);
      await settleActivation(tester);
      await tester.pump(const Duration(milliseconds: 200));

      final controller = playbackOf(tester, NoteCardAction.delete);
      final reached = controller.value;
      expect(reached, greaterThan(0));
      expect(controller.isAnimating, isTrue);

      for (var step = 0; step < 5; step++) {
        final inside =
            circleCentre(tester, NoteCardAction.delete) +
            Offset(step.toDouble(), 0);
        await gesture.moveTo(globalPoint(tester, inside));
        await tester.pump();
        expect(
          identical(playbackOf(tester, NoteCardAction.delete), controller),
          isTrue,
          reason: 'the animation was rebuilt at move $step',
        );
        expect(
          controller.value,
          reached,
          reason: 'the animation restarted at move $step',
        );
        expect(controller.isAnimating, isTrue);
      }

      await tester.pump(const Duration(milliseconds: 100));
      expect(controller.value, greaterThan(reached));

      await gesture.up();
      await tester.pump();
    });

    testWidgets('a release stops the pass wherever the pointer ended', (
      tester,
    ) async {
      await tester.pumpWidget(hosted(actionable(onDelete: () {})));
      final gesture = await dragOnto(tester, NoteCardAction.delete);
      await settleActivation(tester);
      await tester.pump(const Duration(milliseconds: 200));
      final controller = playbackOf(tester, NoteCardAction.delete);

      await gesture.up();
      await tester.pump();

      expect(find.byType(Lottie), findsNothing);
      expect(
        controller.isAnimating,
        isFalse,
        reason: 'the animation outlived the gesture',
      );
    });

    testWidgets('a cancelled gesture stops the pass too', (tester) async {
      var deletes = 0;
      var shares = 0;
      await tester.pumpWidget(
        hosted(actionable(onDelete: () => deletes++, onShare: () => shares++)),
      );
      final gesture = await dragOnto(tester, NoteCardAction.share);
      await settleActivation(tester);
      await tester.pump(const Duration(milliseconds: 200));
      final controller = playbackOf(tester, NoteCardAction.share);

      await gesture.moveTo(globalPoint(tester, Offset(0, -40)));
      await tester.pump();
      await gesture.cancel();
      await tester.pump();

      expect(find.byType(Lottie), findsNothing);
      expect(controller.isAnimating, isFalse);
      expect(deletes, 0);
      expect(shares, 0);
    });
  });

  group('the animation is feedback and never dispatches', () {
    testWidgets('activation alone runs nothing', (tester) async {
      var deletes = 0;
      var shares = 0;
      await tester.pumpWidget(
        hosted(actionable(onDelete: () => deletes++, onShare: () => shares++)),
      );
      final gesture = await dragOnto(tester, NoteCardAction.delete);
      await settleActivation(tester);
      await tester.pump(const Duration(milliseconds: 400));

      expect(animationIn(NoteCardAction.delete), findsOneWidget);
      expect(deletes, 0, reason: 'the animation dispatched Delete');
      expect(shares, 0, reason: 'the animation dispatched Share');

      await gesture.up();
      await tester.pump();
      expect(deletes, 1);
      expect(shares, 0);
    });

    testWidgets('a release over a target still runs exactly once', (
      tester,
    ) async {
      var deletes = 0;
      await tester.pumpWidget(hosted(actionable(onDelete: () => deletes++)));
      final gesture = await dragOnto(tester, NoteCardAction.delete);
      await settleActivation(tester);
      await gesture.up();
      await tester.pump();
      expect(deletes, 1);

      final recogniser = cardRecogniser(tester);
      recogniser.onLongPressEnd!(
        const LongPressEndDetails(globalPosition: Offset.zero),
      );
      await tester.pump();
      expect(deletes, 1);
    });
  });
}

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
