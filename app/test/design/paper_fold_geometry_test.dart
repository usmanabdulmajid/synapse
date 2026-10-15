library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

const Size cardSize = Size(360, 120);

const Size sheet = Size(360, SynapsePaper.cardHeight);

const double _root2 = 1.4142135623730951;

double restingLeg(double height) => _root2 * SynapsePaper.restingFold(height);

Offset foldedCornerFor(Offset t, {Size size = cardSize}) =>
    Offset(size.width, 0) + t;

PaperFold foldAt(Offset foldedCorner, {Size size = cardSize}) =>
    PaperFold(size: size, foldedCorner: foldedCorner);

bool isValidFoldedCorner(Offset c, Size size) {
  final w = size.width;
  final h = size.height;
  final a = restingLeg(h);
  if (c.dx <= 0 || c.dx >= w || c.dy <= 0 || c.dy >= h) return false;
  if (c.dx > w - a || c.dy < a) return false;
  final tx = c.dx - w;
  final ty = c.dy;
  if (tx >= 0 || ty <= 0) return false;
  final l2 = tx * tx + ty * ty;
  final pTopX = w + l2 / (2 * tx);
  final pRightY = l2 / (2 * ty);
  return pTopX >= 0 && pTopX <= w && pRightY >= 0 && pRightY <= h;
}

double deepestTravelY(Size size) =>
    2 *
    size.width *
    size.width *
    size.height /
    (size.width * size.width + size.height * size.height);

double triangleArea(Offset a, Offset b, Offset c) =>
    (a.dx * (b.dy - c.dy) + b.dx * (c.dy - a.dy) + c.dx * (a.dy - b.dy)).abs() /
    2;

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

void expectValidFold(PaperFold geometry, Size size, String reason) {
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
  expect(
    geometry.crease.from.dx,
    inInclusiveRange(-1e-9, size.width + 1e-9),
    reason: 'the crease left the top edge $reason',
  );
  expect(
    geometry.crease.to.dy,
    inInclusiveRange(-1e-9, size.height + 1e-9),
    reason: 'the crease left the right edge $reason',
  );

  expect(
    geometry.reflectionOf(geometry.corner),
    offsetCloseTo(geometry.foldedCorner, 1e-6),
    reason: 'the flap detached from the corner $reason',
  );
  expect(geometry.isAttached, isTrue, reason: reason);
  expect(geometry.isSimple, isTrue, reason: reason);
  expect(geometry.foldArea, greaterThan(0), reason: 'degenerate $reason');
}

void main() {
  group('the crease is the perpendicular bisector of the corner travel', () {
    final foldedCorners = <Offset>[
      const Offset(300, 60),
      const Offset(320, 30),
      const Offset(290, 50),
    ];

    test('it passes through the midpoint, at right angles to the travel', () {
      for (final folded in foldedCorners) {
        final geometry = foldAt(folded);
        expect(geometry.corner, const Offset(360, 0));
        expect(geometry.foldedCorner, offsetCloseTo(folded, 1e-9));

        final midpoint = (geometry.corner + geometry.foldedCorner) / 2;
        expect(
          geometry.sideOfCrease(midpoint).abs(),
          lessThan(1e-9),
          reason: 'the crease misses the midpoint at $folded',
        );

        final along = geometry.foldedCorner - geometry.corner;
        final across = geometry.crease.to - geometry.crease.from;
        expect(
          along.dx * across.dx + along.dy * across.dy,
          closeTo(0, 1e-9),
          reason: 'the crease is not perpendicular at $folded',
        );

        expect(geometry.crease.from.dy, closeTo(0, 1e-9));
        expect(geometry.crease.to.dx, closeTo(360, 1e-9));
      }
    });

    test('the fold is the removed triangle reflected across the crease', () {
      for (final folded in foldedCorners) {
        final geometry = foldAt(folded);

        expect(
          geometry.reflectionOf(geometry.corner),
          offsetCloseTo(geometry.foldedCorner, 1e-9),
        );

        expect(
          geometry.reflectionOf(geometry.crease.from),
          offsetCloseTo(geometry.crease.from, 1e-6),
        );
        expect(
          geometry.reflectionOf(geometry.crease.to),
          offsetCloseTo(geometry.crease.to, 1e-6),
        );

        final removed = <Offset>[
          geometry.crease.from,
          geometry.corner,
          geometry.crease.to,
        ];
        final flap = [
          for (final point in removed) geometry.reflectionOf(point),
        ];
        expectSamePoints(flap, [
          geometry.crease.from,
          geometry.foldedCorner,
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
      }
    });

    test(
      'the crease endpoints are derived from the corner travel, by hand',
      () {
        final geometry = foldAt(const Offset(290, 50));
        expect(
          geometry.crease.from,
          offsetCloseTo(const Offset(360 - 7400 / 140, 0), 1e-6),
        );
        expect(
          geometry.crease.to,
          offsetCloseTo(const Offset(360, 7400 / 100), 1e-6),
        );
        expect(geometry.crease.from.dx, closeTo(307.142857, 1e-6));
        expect(geometry.crease.to.dy, closeTo(74, 1e-9));
      },
    );
  });

  group('the crease orientation follows the drag', () {
    test('down, left and diagonal drags produce different creases', () {
      final down = PaperFold.forTravel(
        size: sheet,
        travel: const Offset(0, 60),
      );
      final left = PaperFold.forTravel(
        size: sheet,
        travel: const Offset(-60, 0),
      );
      final diagonal = PaperFold.forTravel(
        size: sheet,
        travel: const Offset(-60, 60),
      );

      expect(
        down.foldedCorner,
        offsetCloseTo(const Offset(360 - 48.7904, 108.7904), 1e-4),
      );
      expect(
        left.foldedCorner,
        offsetCloseTo(const Offset(360 - 108.7904, 48.7904), 1e-4),
      );
      expect(
        diagonal.foldedCorner,
        offsetCloseTo(const Offset(360 - 108.7904, 108.7904), 1e-4),
      );

      final downDir = down.crease.to - down.crease.from;
      final leftDir = left.crease.to - left.crease.from;
      final diagonalDir = diagonal.crease.to - diagonal.crease.from;

      expect(downDir.dy / downDir.dx, lessThan(1));
      expect(leftDir.dy / leftDir.dx, greaterThan(1));
      expect(diagonalDir.dy / diagonalDir.dx, closeTo(1, 1e-9));

      expect(downDir.dx, isNot(closeTo(leftDir.dx, 1e-9)));
      expect(downDir.dy, isNot(closeTo(leftDir.dy, 1e-9)));
      expect(downDir.dy, isNot(closeTo(diagonalDir.dy, 1e-9)));
      expect(leftDir.dx, isNot(closeTo(diagonalDir.dx, 1e-9)));
      expect(down.foldedCorner, isNot(offsetCloseTo(left.foldedCorner, 1e-9)));
      expect(
        left.foldedCorner,
        isNot(offsetCloseTo(diagonal.foldedCorner, 1e-9)),
      );
      expect(
        down.foldedCorner,
        isNot(offsetCloseTo(diagonal.foldedCorner, 1e-9)),
      );

      for (final geometry in [down, left, diagonal]) {
        expectValidFold(geometry, sheet, 'at ${geometry.foldedCorner}');
        expect(geometry.foldedArea(sheet), closeTo(geometry.foldArea, 1e-6));
      }
    });

    test('up and right drags return the fold to its resting corner', () {
      final resting = PaperFold.resting(sheet);
      for (final travel in [
        const Offset(0, -60),
        const Offset(60, 0),
        const Offset(60, -60),
      ]) {
        final geometry = PaperFold.forTravel(size: sheet, travel: travel);
        expect(
          geometry.foldedCorner,
          offsetCloseTo(resting.foldedCorner, 1e-9),
          reason: 'a $travel drag did not return to rest',
        );
        expect(geometry.crease.from, offsetCloseTo(resting.crease.from, 1e-9));
        expect(geometry.crease.to, offsetCloseTo(resting.crease.to, 1e-9));
      }
    });
  });

  group('the fold is attached, simple, and tiles the card everywhere', () {
    test('a swept grid of valid positions holds every invariant', () {
      var valid = 0;
      for (var x = 0.0; x <= cardSize.width; x += 15) {
        for (var y = 0.0; y <= cardSize.height; y += 10) {
          final c = Offset(x, y);
          final reason = 'at C\' $c';
          final geometry = foldAt(c);
          if (isValidFoldedCorner(c, cardSize)) {
            valid++;

            expect(
              geometry.foldedCorner,
              offsetCloseTo(c, 1e-6),
              reason: 'a valid position was moved $reason',
            );
            expectValidFold(geometry, cardSize, reason);

            expect(
              geometry.foldedArea(cardSize),
              closeTo(geometry.foldArea, 1e-6),
              reason: 'the flap is not the shape that was removed $reason',
            );
            expect(
              cardSize.width * cardSize.height -
                  geometry.foldArea +
                  geometry.foldedArea(cardSize),
              closeTo(cardSize.width * cardSize.height, 1e-6),
              reason: 'the pieces do not tile the card $reason',
            );

            final foldedSide = geometry.sideOfCrease(geometry.foldedCorner);
            expect(
              geometry.sideOfCrease(geometry.corner),
              closeTo(-foldedSide, 1e-6),
              reason: 'the fold is not the corner mirrored $reason',
            );
            expect(foldedSide, greaterThan(0), reason: reason);
            expect(
              geometry.sideOfCrease(
                Offset(cardSize.width / 2, cardSize.height / 2),
              ),
              greaterThan(0),
              reason: 'the card\'s middle is not on the fold\'s side $reason',
            );
          } else {
            expectValidFold(geometry, cardSize, '$reason (clamped)');
            expect(
              geometry.foldedArea(cardSize),
              closeTo(geometry.foldArea, 1e-6),
              reason: 'a clamped fold does not tile $reason',
            );
          }
        }
      }

      expect(valid, greaterThan(40));
    });

    test('the geometry stays valid at the edges without freezing', () {
      final near = foldAt(const Offset(260, 209), size: sheet);
      final nearer = foldAt(const Offset(260, 208), size: sheet);
      final far = foldAt(const Offset(260, 200), size: sheet);

      for (final geometry in [near, nearer, far]) {
        expectValidFold(geometry, sheet, 'at ${geometry.foldedCorner}');
        expect(geometry.foldedArea(sheet), closeTo(geometry.foldArea, 1e-6));
      }

      expect(
        near.crease.to.dy - nearer.crease.to.dy,
        greaterThan(0),
        reason: 'the fold froze short of the edge',
      );
      expect(nearer.crease.to.dy - far.crease.to.dy, greaterThan(0));

      expect(near.crease.from.dx, greaterThan(0));
      expect(near.crease.to.dy, lessThan(sheet.height));
    });

    test('a drag beyond the card clamps to the corner-fold boundary', () {
      final down = PaperFold.forTravel(
        size: sheet,
        travel: const Offset(0, 10000),
      );
      expectValidFold(down, sheet, 'after an extreme downward drag');
      expect(down.foldedCorner.dy, closeTo(deepestTravelY(sheet), 1e-6));
      expect(down.foldedCorner.dy, greaterThan(sheet.height));
      expect(down.foldedCorner.dx, greaterThan(0));
      expect(down.crease.from.dx, greaterThanOrEqualTo(0));
      expect(down.crease.to.dy, lessThanOrEqualTo(sheet.height));

      final left = PaperFold.forTravel(
        size: sheet,
        travel: const Offset(-10000, 0),
      );
      expectValidFold(left, sheet, 'after an extreme leftward drag');
      expect(left.foldedCorner.dx, greaterThanOrEqualTo(0));
      expect(left.crease.from.dx, greaterThanOrEqualTo(0));

      expect(left.foldedArea(sheet), closeTo(left.foldArea, 1e-6));
      expect(down.foldedArea(sheet), lessThan(down.foldArea));
    });
  });

  group('the peel extends below the card, and stays attached', () {
    test('the corner passes below the card while the hinge stays put', () {
      final below = const <Offset>[
        Offset(210, 250),
        Offset(180, 280),
        Offset(160, 300),
      ];
      for (final c in below) {
        final geometry = foldAt(c, size: sheet);
        final reason = 'at C\' $c';

        expect(geometry.foldedCorner, offsetCloseTo(c, 1e-6), reason: reason);
        expect(
          geometry.foldedCorner.dy,
          greaterThan(sheet.height),
          reason: reason,
        );
        expectValidFold(geometry, sheet, reason);
      }
    });

    test('the flap vertex hangs below the card, the hinge vertices do not', () {
      final geometry = foldAt(const Offset(180, 280), size: sheet);
      expect(geometry.foldedCorner.dy, greaterThan(sheet.height));
      expect(geometry.crease.from.dy, closeTo(0, 1e-9));
      expect(geometry.crease.to.dx, closeTo(sheet.width, 1e-9));
      expect(geometry.crease.to.dy, inInclusiveRange(0, sheet.height));
    });

    test('the flap stays attached and coherent at extended positions', () {
      final below = const <Offset>[
        Offset(210, 250),
        Offset(180, 280),
        Offset(160, 300),
      ];
      for (final c in below) {
        final geometry = foldAt(c, size: sheet);
        final reason = 'at C\' $c';

        final flapArea = triangleArea(
          geometry.crease.from,
          geometry.foldedCorner,
          geometry.crease.to,
        );
        expect(flapArea, closeTo(geometry.foldArea, 1e-6), reason: reason);

        expect(
          geometry.reflectionOf(geometry.corner),
          offsetCloseTo(geometry.foldedCorner, 1e-6),
          reason: reason,
        );
        expect(
          geometry.reflectionOf(geometry.crease.from),
          offsetCloseTo(geometry.crease.from, 1e-6),
          reason: reason,
        );
        expect(
          geometry.reflectionOf(geometry.crease.to),
          offsetCloseTo(geometry.crease.to, 1e-6),
          reason: reason,
        );

        final foldedSide = geometry.sideOfCrease(geometry.foldedCorner);
        expect(
          geometry.sideOfCrease(geometry.corner),
          closeTo(-foldedSide, 1e-6),
          reason: reason,
        );

        expect(geometry.foldedArea(sheet), lessThan(geometry.foldArea));
      }
    });

    test('the fold keeps changing as the pointer moves below the card', () {
      final near = foldAt(const Offset(180, 250), size: sheet);
      final far = foldAt(const Offset(180, 280), size: sheet);
      expect(near.foldedCorner.dy, greaterThan(sheet.height));
      expect(far.foldedCorner.dy, greaterThan(near.foldedCorner.dy));
      expect(
        (far.foldedCorner - near.foldedCorner).distance,
        greaterThan(0),
        reason: 'the fold froze below the card',
      );
      expect(
        (far.crease.to - near.crease.to).distance,
        greaterThan(0),
        reason: 'the crease froze below the card',
      );
      expectValidFold(near, sheet, 'near');
      expectValidFold(far, sheet, 'far');
    });
  });

  group('the resting card reproduces today\'s corner', () {
    test('the resting corner and crease are the values the old model drew', () {
      final resting = PaperFold.resting(cardSize);
      final leg = restingLeg(cardSize.height);

      expect(resting.foldedCorner, offsetCloseTo(Offset(360 - leg, leg), 1e-9));
      expect(resting.crease.from, offsetCloseTo(Offset(360 - leg, 0), 1e-9));
      expect(resting.crease.to, offsetCloseTo(Offset(360, leg), 1e-9));

      expect(resting.travel, offsetCloseTo(Offset(-leg, leg), 1e-9));
      expect(
        resting.foldArea,
        closeTo(
          SynapsePaper.restingFold(120) * SynapsePaper.restingFold(120),
          1e-9,
        ),
      );
      expect(resting.isResting, isTrue);
      expect(resting.isAttached, isTrue);
      expect(resting.isSimple, isTrue);
    });

    test('a press at the corner folds nothing extra', () {
      final resting = PaperFold.resting(cardSize);
      for (final travel in [
        Offset.zero,
        const Offset(0, -5),
        const Offset(5, 0),
        const Offset(5, -5),
      ]) {
        expect(
          PaperFold.forTravel(size: cardSize, travel: travel).foldedCorner,
          offsetCloseTo(resting.foldedCorner, 1e-9),
        );
      }
    });
  });

  group('the fold is read from a displacement, not a position', () {
    test('C\' = C + resting travel + the drag, wherever the drag began', () {
      final resting = SynapsePaper.restingCorner(sheet);

      for (final travel in [
        const Offset(-40, 0),
        const Offset(0, 40),
        const Offset(-40, 40),
        const Offset(-20, 60),
      ]) {
        final geometry = PaperFold.forTravel(size: sheet, travel: travel);
        expect(
          geometry.foldedCorner,
          offsetCloseTo(resting + travel, 1e-9),
          reason: 'the fold depended on something other than the travel',
        );
        expectValidFold(geometry, sheet, 'at $travel');
      }
    });

    test('an interrupted return carries on from where it had reached', () {
      final halfway = Offset(360 - 80, 120);
      final geometry = PaperFold.forTravel(
        size: sheet,
        travel: Offset.zero,
        foldedCorner: halfway,
      );
      expect(geometry.foldedCorner, offsetCloseTo(halfway, 1e-9));
      expect(
        PaperFold.forTravel(
          size: sheet,
          travel: const Offset(-60, 0),
          foldedCorner: halfway,
        ).foldedCorner,
        offsetCloseTo(halfway + const Offset(-60, 0), 1e-9),
      );
    });

    test('a direction reversal moves the crease continuously, no snap', () {
      final resting = SynapsePaper.restingCorner(sheet);

      final path = <Offset>[
        const Offset(0, 60),
        const Offset(-80, 60),
        const Offset(-80, 20),
      ];
      PaperFold previous = PaperFold.resting(sheet);
      for (final travel in path) {
        final geometry = PaperFold.forTravel(size: sheet, travel: travel);

        expect(
          geometry.foldedCorner,
          offsetCloseTo(resting + travel, 1e-9),
          reason: 'the crease did not follow C\' = C + travel at $travel',
        );
        expectValidFold(geometry, sheet, 'at $travel');
        expect(
          geometry.foldedArea(sheet),
          closeTo(geometry.foldArea, 1e-6),
          reason: 'a gap or overlap opened at $travel',
        );

        expect(
          (geometry.crease.to - previous.crease.to).distance,
          greaterThan(0),
          reason: 'the crease did not move at $travel',
        );
        previous = geometry;
      }
    });
  });

  group(
    'the scalar diagonal model the rework replaces cannot see the free axis',
    () {
      Offset diagonalFoldedCorner(Offset travel) {
        final resting = SynapsePaper.restingFold(sheet.height);
        final max = math.min(sheet.width / 2, sheet.height / _root2);
        final span = _root2 * sheet.width * 0.45;
        final progress = (((travel.dy - travel.dx) / _root2) / span).clamp(
          0.0,
          1.0,
        );
        final fold = resting + progress * (max - resting);
        return Offset(sheet.width - _root2 * fold, _root2 * fold);
      }

      test('it collapses down and left into one crease', () {
        final down = diagonalFoldedCorner(const Offset(0, 60));
        final left = diagonalFoldedCorner(const Offset(-60, 0));
        expect(down.dx - down.dy, closeTo(left.dx - left.dy, 1e-9));

        final reworkDown = PaperFold.forTravel(
          size: sheet,
          travel: const Offset(0, 60),
        );
        final reworkLeft = PaperFold.forTravel(
          size: sheet,
          travel: const Offset(-60, 0),
        );
        expect(
          reworkDown.foldedCorner.dx,
          isNot(closeTo(reworkLeft.foldedCorner.dx, 1e-9)),
        );
        expect(
          reworkDown.foldedCorner.dy,
          isNot(closeTo(reworkLeft.foldedCorner.dy, 1e-9)),
        );
      });

      test('it cannot follow C\' = C + travel off the diagonal', () {
        final travel = const Offset(-80, 20);
        final diagonal = diagonalFoldedCorner(travel);
        final rework = PaperFold.forTravel(
          size: sheet,
          travel: travel,
        ).foldedCorner;

        expect(
          (sheet.width - diagonal.dx) - diagonal.dy,
          closeTo(0, 1e-9),
          reason: 'the diagonal model left its own diagonal',
        );

        final expected = SynapsePaper.restingCorner(sheet) + travel;
        expect(rework, offsetCloseTo(expected, 1e-9));
        expect(
          (sheet.width - rework.dx) - rework.dy,
          isNot(closeTo(0, 1e-9)),
          reason: 'the rework stayed on the diagonal',
        );
      });
    },
  );
}

Matcher offsetCloseTo(Offset expected, double tolerance) => predicate<Offset>(
  (actual) =>
      (actual.dx - expected.dx).abs() <= tolerance &&
      (actual.dy - expected.dy).abs() <= tolerance,
  'within $tolerance of $expected',
);
