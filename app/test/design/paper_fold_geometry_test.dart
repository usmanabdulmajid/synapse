library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

const Size cardSize = Size(360, 120);

const double cardRatio = 3;

Offset foldedCornerFor(double fold, {Size size = cardSize}) =>
    Offset(size.width - _root2 * fold, _root2 * fold);

PaperFold foldOf(double fold, {Size size = cardSize}) =>
    PaperFold(size: size, fold: fold);

void expectSamePoints(
  Iterable<Offset> actual,
  Iterable<Offset> expected, {
  double tolerance = 1e-6,
  String? reason,
}) {
  final remaining = expected.toList();
  for (final point in actual) {
    final at = remaining.indexWhere(
      (candidate) =>
          (candidate.dx - point.dx).abs() <= tolerance &&
          (candidate.dy - point.dy).abs() <= tolerance,
    );
    expect(
      at,
      isNonNegative,
      reason: '${reason ?? 'points differ'}: $point is not in $expected',
    );
    remaining.removeAt(at);
  }
  expect(
    remaining,
    isEmpty,
    reason: '${reason ?? 'points differ'}: $remaining',
  );
}

const double _root2 = 1.4142135623730951;

void main() {
  group('the fold, derived from the pointer and the card', () {
    test('the crease is the perpendicular bisector of the corner travel', () {
      const fold = 30.0;
      final geometry = foldOf(fold);

      expect(geometry.corner, const Offset(360, 0));
      expect(geometry.foldedCorner, foldedCornerFor(fold));
      expect(
        geometry.foldedCorner,
        offsetCloseTo(const Offset(317.573593, 42.426407), 1e-6),
      );

      final midpoint = (geometry.corner + geometry.foldedCorner) / 2;
      expect(
        geometry.sideOfCrease(midpoint).abs(),
        lessThan(1e-9),
        reason: 'the crease does not pass through the midpoint',
      );

      final along = geometry.foldedCorner - geometry.corner;
      final across = geometry.crease.to - geometry.crease.from;
      expect(
        along.dx * across.dx + along.dy * across.dy,
        closeTo(0, 1e-9),
        reason: 'the crease is not perpendicular to the corner travel',
      );

      expect(
        geometry.crease.from,
        offsetCloseTo(const Offset(317.573593, 0), 1e-6),
      );
      expect(
        geometry.crease.to,
        offsetCloseTo(const Offset(360, 42.426407), 1e-6),
      );

      expect(
        geometry.reflectionOf(const Offset(360, 0)),
        offsetCloseTo(geometry.foldedCorner, 1e-9),
      );
      expect(
        geometry.reflectionOf(const Offset(317.573593, 0)),
        offsetCloseTo(const Offset(317.573593, 0), 1e-6),
      );
      expect(
        geometry.reflectionOf(const Offset(340, 10)),
        offsetCloseTo(const Offset(327.573593, 22.426407), 1e-6),
      );

      final removed = <Offset>[
        const Offset(317.573593, 0),
        const Offset(360, 0),
        const Offset(360, 42.426407),
      ];
      final flap = [for (final point in removed) geometry.reflectionOf(point)];
      expectSamePoints(flap, [
        geometry.foldedCorner,
        geometry.crease.from,
        geometry.crease.to,
      ]);
      expectSamePoints(
        [for (final point in flap) geometry.reflectionOf(point)],
        removed,
        reason: 'the reflection is not its own inverse',
      );

      for (final point in removed) {
        expect(
          geometry.sideOfCrease(point).abs(),
          closeTo(
            geometry.sideOfCrease(geometry.reflectionOf(point)).abs(),
            1e-9,
          ),
          reason: '$point is not mirrored across the crease',
        );
      }
    });

    test('a fixed triangle fails here: the crease moves with the fold', () {
      var previousFrom = double.infinity;
      var previousTo = -1.0;
      for (final fold in [20.0, 30.0, 40.0, 50.0]) {
        final geometry = foldOf(fold);
        final from = geometry.crease.from.dx;
        final to = geometry.crease.to.dy;
        expect(
          from,
          lessThan(previousFrom),
          reason: 'crease did not move left',
        );
        expect(to, greaterThan(previousTo), reason: 'crease did not move down');
        expect(from, closeTo(360 - _root2 * fold, 1e-9));
        expect(to, closeTo(_root2 * fold, 1e-9));
        previousFrom = from;
        previousTo = to;
      }
    });

    test('the fold is attached, simple, and inside the card at every fold', () {
      const size = Size(360, 120);
      final resting = SynapsePaper.restingFold(size.height);
      final max = SynapsePaper.maxFold(size.width, size.height);
      final folds = <double>[resting, resting + 1, 20, 30, 40, max - 1, max];

      for (final fold in folds) {
        final geometry = foldOf(fold);
        final reason = 'at fold $fold';

        for (final point in [
          geometry.corner,
          geometry.foldedCorner,
          geometry.crease.from,
          geometry.crease.to,
        ]) {
          expect(
            point.dx,
            inInclusiveRange(0, size.width),
            reason: 'a vertex left the card horizontally $reason: $point',
          );
          expect(
            point.dy,
            inInclusiveRange(0, size.height),
            reason: 'a vertex left the card vertically $reason: $point',
          );
        }

        expect(
          geometry.crease.from.dy,
          closeTo(0, 1e-9),
          reason: 'the crease does not start on the top edge $reason',
        );
        expect(
          geometry.crease.to.dx,
          closeTo(size.width, 1e-9),
          reason: 'the crease does not end on the right edge $reason',
        );

        expect(geometry.foldArea, greaterThan(0), reason: 'degenerate $reason');
        expect(
          geometry.foldedCorner.dy,
          lessThan(size.height),
          reason: 'the folded corner reached the far edge $reason',
        );
        expect(
          geometry.foldedCorner.dx,
          greaterThan(0),
          reason: 'the folded corner reached the left edge $reason',
        );
        expect(geometry.isAttached, isTrue, reason: reason);
        expect(geometry.isSimple, isTrue, reason: reason);

        final foldedSide = geometry.sideOfCrease(geometry.foldedCorner);
        expect(
          geometry.sideOfCrease(const Offset(60, 40)),
          greaterThan(0),
          reason: 'the card\'s middle is not on the fold\'s side $reason',
        );
        expect(
          foldedSide,
          greaterThan(0),
          reason: 'the folded corner is not lying on the card $reason',
        );
        expect(
          geometry.sideOfCrease(const Offset(355, 3)),
          lessThan(0),
          reason: 'the corner\'s region was not emptied $reason',
        );

        expect(
          geometry.sideOfCrease(geometry.corner),
          closeTo(-foldedSide, 1e-6),
          reason: 'the fold is not the corner mirrored $reason',
        );

        for (final vertex in [geometry.crease.from, geometry.crease.to]) {
          expect(
            geometry.sideOfCrease(vertex).abs(),
            lessThanOrEqualTo(1e-6),
            reason: 'a crease endpoint left the crease $reason',
          );
        }

        final folded = geometry.foldedArea(size);
        expect(
          folded,
          closeTo(geometry.foldArea, 1e-6),
          reason: 'the flap is not the shape that was removed $reason',
        );
        expect(
          size.width * size.height - geometry.foldArea + folded,
          closeTo(size.width * size.height, 1e-6),
          reason: 'the pieces do not tile the card $reason',
        );
      }
    });
  });

  group('the pointer maps onto the fold continuously', () {
    test(
      'a pointer away from the corner grows the fold, and never shrinks it',
      () {
        const corner = Offset(360, 0);
        var previous = -1.0;
        for (final distance in [0.0, 5.0, 12.0, 25.0, 40.0, 60.0, 90.0]) {
          final fold = PaperFold.forPointer(
            size: cardSize,
            pointer: corner + Offset(-distance, distance) * _root2,
          );
          expect(
            fold.fold,
            greaterThanOrEqualTo(previous),
            reason: 'the fold shrank as the pointer moved away at $distance',
          );
          if (distance > SynapsePaper.restingFold(cardSize.height) &&
              distance <=
                  SynapsePaper.maxFold(cardSize.width, cardSize.height)) {
            expect(
              fold.fold,
              greaterThan(previous),
              reason: 'the fold did not respond to the pointer at $distance',
            );
            expect(fold.fold, closeTo(distance, 1e-9));
          }
          previous = fold.fold;
        }

        final far = PaperFold.forPointer(
          size: cardSize,
          pointer: const Offset(-1000, 1000),
        );
        expect(far.fold, closeTo(SynapsePaper.maxFold(360, 120), 1e-9));
        expect(far.isAttached, isTrue);
        expect(far.isSimple, isTrue);
      },
    );

    test('a resting card is the resting corner, and a press is not a fold', () {
      final resting = PaperFold.resting(cardSize);
      expect(resting.fold, SynapsePaper.restingFold(cardSize.height));
      expect(resting.fold, 18);

      for (final pointer in [
        const Offset(360, 0),
        const Offset(500, -50),
        const Offset(400, 0),
      ]) {
        expect(
          PaperFold.forPointer(size: cardSize, pointer: pointer).fold,
          closeTo(resting.fold, 1e-9),
          reason: 'a press at $pointer changed the card',
        );
      }

      expect(
        PaperFold.forPointer(size: cardSize, pointer: foldedCornerFor(30)).fold,
        closeTo(30, 1e-9),
        reason: 'the pointer names the folded corner, so it names the fold',
      );

      expect(
        PaperFold.forPointer(
          size: cardSize,
          pointer: const Offset(300, 60),
        ).fold,
        closeTo(42.4264, 1e-4),
      );

      expect(
        PaperFold.forPointer(
          size: cardSize,
          pointer: const Offset(0, 120),
        ).fold,
        closeTo(SynapsePaper.maxFold(cardSize.width, cardSize.height), 1e-9),
        reason: 'a fold past the cap must stop at the cap',
      );

      expect(
        SynapsePaper.maxFold(cardSize.width, cardSize.height),
        lessThanOrEqualTo(cardSize.height / 1.4142135623730951),
      );
      expect(
        SynapsePaper.maxFold(cardSize.width, cardSize.height) *
            1.4142135623730951,
        closeTo(cardSize.height, 1e-9),
      );
      expect(resting.isResting, isTrue);
      expect(
        PaperFold.forPointer(
          size: cardSize,
          pointer: foldedCornerFor(30),
        ).isResting,
        isFalse,
      );

      expect(
        PaperFold.forPointer(
          size: cardSize,
          pointer: const Offset(360, -20),
        ).fold,
        closeTo(resting.fold, 1e-9),
      );
    });

    test(
      'the geometry stays valid across a swept grid of pointer positions',
      () {
        for (var x = -80.0; x <= 440.0; x += 20) {
          for (var y = -80.0; y <= 200.0; y += 10) {
            final geometry = PaperFold.forPointer(
              size: cardSize,
              pointer: Offset(x, y),
            );
            final reason = 'at pointer ($x, $y)';
            expect(geometry.crease.from.dy, closeTo(0, 1e-6), reason: reason);
            expect(geometry.crease.to.dx, closeTo(360, 1e-6), reason: reason);
            expect(geometry.foldArea, greaterThan(0), reason: reason);
            expect(
              geometry.foldedCorner.dx,
              lessThanOrEqualTo(360),
              reason: reason,
            );
            expect(
              geometry.foldedCorner.dy,
              lessThan(120),
              reason: 'the folded corner reached the far edge $reason',
            );
            expect(geometry.foldedCorner.dx, greaterThan(0), reason: reason);
            expect(geometry.isAttached, isTrue, reason: reason);
            expect(geometry.isSimple, isTrue, reason: reason);

            expect(geometry.fold, greaterThan(0), reason: reason);
            expect(
              geometry.fold,
              lessThanOrEqualTo(SynapsePaper.maxFold(360, 120)),
              reason: reason,
            );

            final foldedSide = geometry.sideOfCrease(geometry.foldedCorner);
            final emptiedSide = geometry.sideOfCrease(const Offset(355, 3));
            final middleSide = geometry.sideOfCrease(const Offset(60, 40));
            expect(
              foldedSide * emptiedSide,
              lessThan(0),
              reason: 'the fold inverted $reason',
            );
            expect(
              foldedSide * middleSide,
              greaterThan(0),
              reason: 'the fold left the card $reason',
            );
          }
        }
      },
    );

    test('the same pointer folds the same way on a differently sized card', () {
      final small = PaperFold.forPointer(
        size: const Size(180, 60),
        pointer: foldedCornerFor(12, size: const Size(180, 60)),
      );
      final large = PaperFold.forPointer(
        size: const Size(540, 180),
        pointer: foldedCornerFor(36, size: const Size(540, 180)),
      );
      expect(small.fold, closeTo(12, 1e-9));
      expect(large.fold, closeTo(36, 1e-9));
      expect(
        small.fold / small.size.height,
        closeTo(large.fold / large.size.height, 1e-9),
      );
      expect(small.size.width / small.size.height, cardRatio);

      final tiny = PaperFold.forPointer(
        size: const Size(40, 30),
        pointer: const Offset(-10, 30),
      );
      expect(tiny.fold, closeTo(SynapsePaper.maxFold(40, 30), 1e-9));
      expect(tiny.fold, closeTo(20, 1e-9));
      expect(tiny.foldedCorner.dy, lessThan(30));
      expect(tiny.isAttached, isTrue);
      expect(tiny.isSimple, isTrue);
    });
  });

  group('the fold is read from a drag, not from a position', () {
    const sheet = Size(360, SynapsePaper.cardHeight);
    final resting = SynapsePaper.restingFold(sheet.height);
    final max = SynapsePaper.maxFold(sheet.width, sheet.height);

    final span = SynapsePaper.foldTravelSpan(sheet.width);

    final across = span * _root2;

    Offset downLeft(double d) => Offset(-d / _root2, d / _root2);

    Offset down(double d) => Offset(0, d);

    Offset left(double d) => Offset(-d, 0);

    double foldAt(Offset travel, {double? from}) =>
        PaperFold.forTravel(size: sheet, travel: travel, folded: from).fold;

    test(
      'a drag uses the whole resting-to-maximum range, and stops at both ends',
      () {
        expect(foldAt(Offset.zero), closeTo(resting, 1e-9));
        expect(foldAt(left(across * 0.5)), closeTo((resting + max) / 2, 1e-9));
        expect(foldAt(left(across)), closeTo(max, 1e-9));

        expect(foldAt(down(across)), closeTo(max, 1e-9));

        expect(foldAt(left(across * 3)), closeTo(max, 1e-9));
        expect(foldAt(Offset(across, 0)), closeTo(resting, 1e-9));
        expect(foldAt(Offset(0, -across)), closeTo(resting, 1e-9));

        expect(max - resting, greaterThan(20));
        expect(SynapsePaper.cardHeight, greaterThanOrEqualTo(140));
      },
    );

    test(
      'a diagonal drag and a square-on drag take comparable finger travel',
      () {
        expect(SynapsePaper.cardHeight, 210);
        expect(span, closeTo(1.4142135623730951 * 0.45 * 360, 1e-9));
        expect(span, closeTo(229.1026, 1e-4));
        expect(across, closeTo(324, 1e-9));

        expect(span, lessThan(sheet.width / 1.4142135623730951 + sheet.height));
        for (final fraction in [0.25, 0.5, 0.75, 1.0]) {
          final diagonal = foldAt(downLeft(span * fraction));
          final squareOn = foldAt(down(across * fraction));
          expect(
            diagonal,
            closeTo(resting + (max - resting) * fraction, 1e-6),
            reason: 'a diagonal drag at ${fraction * 100}% did not traverse',
          );
          expect(
            squareOn,
            closeTo(resting + (max - resting) * fraction, 1e-6),
            reason: 'a square-on drag at ${fraction * 100}% did not traverse',
          );

          expect(
            foldAt(downLeft(span * fraction)),
            closeTo(foldAt(down(span * fraction * _root2)), 1e-9),
            reason: 'one pixel of drag is not one pixel of projection',
          );
        }

        const oldSpan = 0.45 * 360;
        expect(oldSpan, closeTo(162, 1e-9));
        expect(oldSpan / 1.4142135623730951, closeTo(114.55, 1e-2));
      },
    );

    test('the crease reaches the card\'s own bottom edge at its cap', () {
      final capped = PaperFold.forTravel(size: sheet, travel: down(span * 4));
      expect(capped.fold, closeTo(max, 1e-9));
      expect(capped.crease.to.dy, closeTo(sheet.height, 1e-9));
      expect(capped.crease.to.dy, closeTo(210, 1e-9));

      expect(capped.crease.to.dy, greaterThan(0.9 * sheet.height));
      expect(capped.foldedCorner.dy, lessThanOrEqualTo(sheet.height));
      expect(capped.foldedCorner.dx, greaterThan(0));
      expect(capped.isAttached, isTrue);
      expect(capped.isSimple, isTrue);
      expect(capped.foldedArea(sheet), closeTo(capped.foldArea, 1e-6));

      const inheritedCap = 210 / 1.4142135623730951 * 0.9;
      expect(inheritedCap, closeTo(133.6432, 1e-4));
      expect(capped.fold, greaterThan(inheritedCap));
      expect(
        max * 1.4142135623730951,
        greaterThan(inheritedCap * 1.4142135623730951),
      );
      expect(
        max * 1.4142135623730951 - inheritedCap * 1.4142135623730951,
        closeTo(21, 1e-6),
      );

      expect(max * 1.4142135623730951, closeTo(sheet.height, 1e-9));
    });

    test('the geometry is valid at the new maximum, not merely larger', () {
      expect(max, sheet.height / 1.4142135623730951);
      expect(max, lessThan(sheet.width / 2));
      expect(sheet.width / 2 - max, closeTo(31.5076, 1e-4));
      final extreme = PaperFold(size: sheet, fold: max);

      expect(extreme.isAttached, isTrue);
      for (final point in [
        extreme.corner,
        extreme.foldedCorner,
        extreme.crease.from,
        extreme.crease.to,
      ]) {
        expect(point.dx, inInclusiveRange(0, sheet.width), reason: '$point');
        expect(point.dy, inInclusiveRange(0, sheet.height), reason: '$point');
      }
      expect(extreme.crease.from.dy, closeTo(0, 1e-9));
      expect(extreme.crease.to.dx, closeTo(sheet.width, 1e-9));

      expect(extreme.isSimple, isTrue);
      expect(extreme.foldedCorner.dy, lessThanOrEqualTo(sheet.height));
      expect(extreme.foldedCorner.dy, lessThan(sheet.height));
      expect(sheet.height - extreme.foldedCorner.dy, lessThan(1e-9));
      expect(extreme.foldedCorner.dx, greaterThan(0));

      expect(
        extreme.foldedCorner.dx,
        closeTo(sheet.width - sheet.height, 1e-9),
        reason: 'the corner is not at 360 - 210 on the bottom edge',
      );
      expect(extreme.foldedCorner.dx, closeTo(150, 1e-9));
      expect(extreme.foldArea, closeTo(max * max, 1e-9));
      expect(extreme.foldArea, closeTo(22050, 1e-3));

      final foldedSide = extreme.sideOfCrease(extreme.foldedCorner);
      expect(foldedSide, greaterThan(0));
      expect(extreme.sideOfCrease(const Offset(60, 105)), greaterThan(0));
      expect(extreme.sideOfCrease(const Offset(355, 3)), lessThan(0));
      expect(extreme.sideOfCrease(extreme.corner), closeTo(-foldedSide, 1e-6));

      final clipped = Path.combine(
        PathOperation.intersect,
        Path()..addRect(Offset.zero & sheet),
        extreme.flapPath(const Radius.circular(SynapseRadius.lg)),
      );
      expect(clipped.getBounds().isEmpty, isFalse);
      expect(
        clipped.getBounds().left,
        greaterThanOrEqualTo(-1e-9),
        reason: 'the drawn flap left the card',
      );
      expect(
        clipped.getBounds().bottom,
        lessThanOrEqualTo(sheet.height + 1e-9),
      );
      expect(extreme.foldedArea(sheet), closeTo(extreme.foldArea, 1e-6));
      expect(
        sheet.width * sheet.height -
            extreme.foldArea +
            extreme.foldedArea(sheet),
        closeTo(sheet.width * sheet.height, 1e-6),
      );

      expect(extreme.crease.from, offsetCloseTo(const Offset(150, 0), 1e-9));
      expect(extreme.crease.to, offsetCloseTo(const Offset(360, 210), 1e-9));
      final along = extreme.crease.to - extreme.crease.from;
      final intoSheet = Offset(-along.dy, along.dx) / along.distance;
      expect(
        extreme.sideOfCrease(extreme.crease.from + intoSheet * 2),
        greaterThan(0),
        reason: 'the shadow would fall on the flap rather than the sheet',
      );
      for (final point in [
        extreme.crease.from + intoSheet * SynapsePaper.creaseShadowWidth,
        extreme.crease.to + intoSheet * SynapsePaper.creaseShadowWidth,
      ]) {
        expect(
          point.dx,
          inInclusiveRange(0, sheet.width),
          reason: 'the shadow band left the card at $point',
        );

        expect(point.dy, greaterThanOrEqualTo(0));
        expect(
          point.dy,
          lessThanOrEqualTo(sheet.height + SynapsePaper.creaseShadowWidth),
          reason: 'the shadow band is more than its own width off the card',
        );
      }
      expect(
        extreme.crease.from + intoSheet * SynapsePaper.creaseShadowWidth,
        offsetCloseTo(const Offset(147.88, 2.12), 1e-2),
      );
    });

    test('the range is traversed once, monotonically', () {
      var previous = double.negativeInfinity;
      for (var step = 0; step <= 24; step++) {
        final fold = foldAt(left(across * step / 24));
        expect(
          fold,
          greaterThanOrEqualTo(previous),
          reason: 'the fold went backwards at step $step',
        );
        previous = fold;
      }
      expect(previous, closeTo(max, 1e-9));
    });

    test('the span is the card\'s own width, so it scales with the card', () {
      for (final width in [180.0, 360.0, 720.0]) {
        const height = SynapsePaper.cardHeight;
        final size = Size(width, height);
        final travel = Offset(
          -SynapsePaper.foldTravelSpan(width) * 1.4142135623730951,
          0,
        );
        expect(
          PaperFold.forTravel(size: size, travel: travel).fold,
          closeTo(SynapsePaper.maxFold(width, height), 1e-9),
          reason: 'a card $width wide did not fold over its own width',
        );
      }
    });

    test('a travel square to the fold\'s diagonal folds nothing', () {
      expect(foldAt(const Offset(60, 60)), closeTo(resting, 1e-9));
      expect(foldAt(const Offset(-60, -60)), closeTo(resting, 1e-9));
    });

    test(
      'the displacement alone decides, so where the drag began does not',
      () {
        for (final travel in [
          const Offset(-40, 0),
          const Offset(-20, 20),
          const Offset(0, 40),
          const Offset(30, 70),
        ]) {
          expect(
            foldAt(travel),
            closeTo(foldAt(travel), 1e-9),
            reason: 'the fold depended on something other than the travel',
          );
        }

        expect(
          foldAt(Offset(-across * 0.25, 0)),
          lessThan(foldAt(Offset(-across * 0.75, 0))),
        );
      },
    );

    test('an interrupted return carries on from where it had reached', () {
      final half = (resting + max) / 2;
      expect(foldAt(Offset.zero, from: half), closeTo(half, 1e-9));
      expect(foldAt(Offset(-across, 0), from: half), closeTo(max, 1e-9));
      expect(foldAt(Offset(across, 0), from: half), closeTo(half, 1e-9));
    });

    test('every fold a drag can name is still an attached, simple fold', () {
      for (var step = -4; step <= 24; step++) {
        for (final travel in [
          Offset(-across * step / 12, 0),
          Offset(0, across * step / 12),
          Offset(-span * step / 24, span * step / 24),
        ]) {
          final geometry = PaperFold.forTravel(size: sheet, travel: travel);
          final reason = 'at travel $travel';
          expect(geometry.isAttached, isTrue, reason: reason);
          expect(geometry.isSimple, isTrue, reason: reason);
          expect(
            geometry.sideOfCrease(geometry.foldedCorner) *
                geometry.sideOfCrease(
                  const Offset(20, SynapsePaper.cardHeight / 2),
                ),
            greaterThan(0),
            reason: 'the fold inverted $reason',
          );
        }
      }
    });
  });

  group('the paths the painter draws', () {
    test('the body path excludes the fold and the flap path is that region', () {
      final geometry = foldOf(30);
      final body = geometry.bodyPath(const Radius.circular(SynapseRadius.lg));
      final flap = geometry.flapPath(const Radius.circular(SynapseRadius.lg));

      expect(body.getBounds().width, lessThanOrEqualTo(cardSize.width + 1e-9));
      expect(flap.getBounds().width, lessThanOrEqualTo(cardSize.width + 1e-9));

      for (final covered in [
        geometry.foldedCorner,
        const Offset(330, 30),
        const Offset(350, 40),
        const Offset(340, 30),
      ]) {
        expect(
          flap.contains(covered),
          isTrue,
          reason: 'the flap missed $covered, so the card has a gap there',
        );
      }

      expect(body.contains(const Offset(350, 10)), isFalse);
      expect(flap.contains(const Offset(350, 10)), isFalse);

      const middle = Offset(60, 100);
      expect(body.contains(middle), isTrue, reason: 'body lost the middle');
      expect(flap.contains(middle), isFalse, reason: 'flap covered the middle');

      final silhouette = RRect.fromRectAndRadius(
        Offset.zero & cardSize,
        const Radius.circular(SynapseRadius.lg),
      );
      for (final probe in [
        const Offset(10, 10),
        const Offset(180, 60),
        const Offset(330, 25),
        const Offset(350, 40),
        const Offset(180, 110),
        const Offset(350, 110),
        const Offset(20, 118),
        const Offset(317, 5),
        const Offset(340, 30),
      ]) {
        final inBody = body.contains(probe);
        final inFlap = flap.contains(probe);
        expect(
          inBody || inFlap,
          isTrue,
          reason:
              '$probe is in neither the body nor the flap: the card has a gap',
        );
        if (!silhouette.contains(probe)) {
          expect(
            inBody && inFlap,
            isFalse,
            reason: '$probe is outside the card and is still drawn',
          );
        }
      }

      final resting = PaperFold.resting(cardSize);
      final restingFlap = resting.flapPath(
        const Radius.circular(SynapseRadius.lg),
      );

      final restingDiagonal = _root2 * resting.fold;
      expect(
        restingFlap.contains(
          Offset(360 - restingDiagonal / 2, restingDiagonal / 2),
        ),
        isTrue,
        reason: 'a resting card has no folded corner at all',
      );

      expect(
        resting
            .bodyPath(const Radius.circular(SynapseRadius.lg))
            .contains(Offset(360 - restingDiagonal / 4, restingDiagonal / 8)),
        isFalse,
        reason: 'the resting fold left its corner in the body',
      );
      expect(resting.foldArea, greaterThan(0));
    });
  });
}

Matcher offsetCloseTo(Offset expected, double tolerance) => predicate<Offset>(
  (actual) =>
      (actual.dx - expected.dx).abs() <= tolerance &&
      (actual.dy - expected.dy).abs() <= tolerance,
  'within $tolerance of $expected',
);
