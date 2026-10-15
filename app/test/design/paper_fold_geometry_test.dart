library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

const Size sheet = Size(360, SynapsePaper.cardHeight);

const Size row = Size(360, 120);

const double root2 = 1.4142135623730951;

double restingLegOf(Size size) => root2 * SynapsePaper.restingFold(size.height);

Offset anchorOf(Size size) => Offset(size.width, 0);

Offset restingMidOf(Size size) =>
    anchorOf(size) + Offset(-restingLegOf(size) / 2, restingLegOf(size) / 2);

double halfDiagonalOf(Size size) =>
    (Offset(0, size.height) - anchorOf(size)).distance / 2;

Offset centreFromAnchor(Size size) => Offset(-size.width / 2, size.height / 2);

double triangleArea(Offset a, Offset b, Offset c) =>
    (a.dx * (b.dy - c.dy) + b.dx * (c.dy - a.dy) + c.dx * (a.dy - b.dy)).abs() /
    2;

double polygonArea(List<Offset> points) {
  var sum = 0.0;
  for (var i = 0; i < points.length; i++) {
    final a = points[i];
    final b = points[(i + 1) % points.length];
    sum += a.dx * b.dy - b.dx * a.dy;
  }
  return sum.abs() / 2;
}

bool isConvex(List<Offset> points) {
  if (points.length < 3) return false;
  var positive = 0;
  var negative = 0;
  for (var i = 0; i < points.length; i++) {
    final a = points[i];
    final b = points[(i + 1) % points.length];
    final c = points[(i + 2) % points.length];
    final cross = (b.dx - a.dx) * (c.dy - b.dy) - (b.dy - a.dy) * (c.dx - b.dx);
    if (cross > 1e-9) positive++;
    if (cross < -1e-9) negative++;
  }
  return positive == 0 || negative == 0;
}

bool coversItsOwnArea(List<Offset> points) {
  if (points.length < 3) return false;
  var fan = 0.0;
  for (var i = 1; i + 1 < points.length; i++) {
    fan += triangleArea(points.first, points[i], points[i + 1]);
  }
  final area = polygonArea(points);
  return (fan - area).abs() <= 1e-6 * math.max(1, area);
}

List<Offset> creaseCrossings(PaperFold fold) {
  final size = fold.size;
  final t = fold.travel;
  final m = fold.midpoint;
  double line(Offset x) => (x.dx - m.dx) * t.dx + (x.dy - m.dy) * t.dy;
  final corners = <Offset>[
    Offset.zero,
    Offset(size.width, 0),
    Offset(size.width, size.height),
    Offset(0, size.height),
  ];
  final ends = <Offset>[];
  for (var i = 0; i < corners.length; i++) {
    final a = corners[i];
    final b = corners[(i + 1) % corners.length];
    final la = line(a);
    final lb = line(b);
    if (la == 0) {
      ends.add(a);
      continue;
    }
    if (lb == 0) {
      ends.add(b);
      continue;
    }
    if (la.sign == lb.sign) continue;
    ends.add(a + (b - a) * (la / (la - lb)));
  }
  final distinct = <Offset>[];
  for (final end in ends) {
    if (!distinct.any((seen) => (seen - end).distance <= 1e-9)) {
      distinct.add(end);
    }
  }
  return distinct;
}

bool _onLine(PaperFold fold, Offset point) =>
    fold.sideOfCrease(point).abs() <= 1e-6 * fold.travel.distance;

List<Offset> onCrease(PaperFold fold, List<Offset> polygon) => [
  for (final point in polygon)
    if (_onLine(fold, point)) point,
];

List<Offset> cardProbe(Size size) => [
  for (var x = 0.0; x <= size.width; x += size.width / 6)
    for (var y = 0.0; y <= size.height; y += size.height / 6) Offset(x, y),
];

void expectHalfPlaneClip(PaperFold fold, String reason) {
  final polygon = fold.removedRegion;
  expect(polygon.length, greaterThanOrEqualTo(3), reason: reason);
  final band = 1e-6 * fold.travel.distance;
  for (final point in polygon) {
    expect(
      fold.sideOfCrease(point),
      lessThanOrEqualTo(band),
      reason: '$reason: $point is on the flap\'s side of the crease',
    );
  }
  final clip = Path()..addPolygon(polygon, true);
  final size = fold.size;
  const margin = 40.0;
  for (var x = -margin; x <= size.width + margin; x += 8) {
    for (var y = -margin; y <= size.height + margin; y += 8) {
      final point = Offset(x, y);
      final side = fold.sideOfCrease(point);
      if (side.abs() <= band) continue;
      final inCard =
          point.dx >= 0 &&
          point.dx <= size.width &&
          point.dy >= 0 &&
          point.dy <= size.height;
      expect(
        clip.contains(point),
        side < 0 && inCard,
        reason: '$reason: the clip disagrees with the half-plane at $point',
      );
    }
  }
}

void expectValidFold(PaperFold fold, String reason) {
  final size = fold.size;
  final polygon = fold.removedRegion;
  final flap = fold.flapRegion;

  expect(
    fold.midpoint,
    offsetCloseTo(anchorOf(size) + fold.travel / 2, 1e-9),
    reason: '$reason: the midpoint is not half the travel',
  );
  final along = fold.crease.to - fold.crease.from;
  if (along.distance > 1e-6) {
    expect(
      along.dx * fold.travel.dx + along.dy * fold.travel.dy,
      closeTo(0, 1e-6 * along.distance * fold.travel.distance),
      reason: '$reason: the crease is not perpendicular to the travel',
    );
  }

  expectHalfPlaneClip(fold, reason);
  expect(
    isConvex(polygon),
    isTrue,
    reason: '$reason: the region is not convex',
  );
  expect(
    coversItsOwnArea(polygon),
    isTrue,
    reason: '$reason: the region is not correctly ordered',
  );
  for (final point in polygon) {
    expect(
      point.dx >= -1e-6 && point.dx <= size.width + 1e-6,
      isTrue,
      reason: '$reason: $point left the card sideways',
    );
    expect(
      point.dy >= -1e-6 && point.dy <= size.height + 1e-6,
      isTrue,
      reason: '$reason: $point left the card vertically',
    );
  }

  expect(flap, [
    for (final point in polygon) fold.reflectionOf(point),
  ], reason: '$reason: the flap is not the reflection of the removed region');
  expect(
    polygonArea(flap),
    closeTo(polygonArea(polygon), 1e-6 * math.max(1, polygonArea(polygon))),
    reason: '$reason: the reflection changed the area',
  );
  expect(
    fold.reflectionOf(fold.corner),
    offsetCloseTo(fold.foldedCorner, 1e-6),
    reason: '$reason: the flap detached from the corner',
  );

  expect(
    onCrease(fold, flap).length,
    onCrease(fold, polygon).length,
    reason: '$reason: the flap does not hang from the same chord',
  );
  expect(
    fold.reflectionOf(fold.crease.from),
    offsetCloseTo(fold.crease.from, 1e-6),
    reason: '$reason: the crease is not its own mirror',
  );
  expect(
    fold.reflectionOf(fold.crease.to),
    offsetCloseTo(fold.crease.to, 1e-6),
    reason: '$reason: the crease is not its own mirror',
  );
  expect(
    fold.sideOfCrease(fold.corner) < 0,
    isTrue,
    reason: '$reason: the anchor is not on the removed side',
  );
  expect(
    fold.sideOfCrease(fold.foldedCorner) > 0,
    isTrue,
    reason: '$reason: the folded corner is not on the flap\'s side',
  );

  expect(fold.foldArea, greaterThan(0), reason: '$reason: degenerate fold');
  expect(fold.isAttached, isTrue, reason: reason);
  expect(fold.isSimple, isTrue, reason: reason);

  final crossings = creaseCrossings(fold);
  if (crossings.length >= 2) {
    expect(
      [fold.crease.from, fold.crease.to],
      unorderedEquals([
        offsetCloseTo(crossings.first, 1e-6),
        offsetCloseTo(crossings[1], 1e-6),
      ]),
      reason: '$reason: the crease\'s ends are not the line\'s crossings',
    );
  }
}

List<Offset> inwardTravels(double distance) => [
  Offset(0, distance),
  Offset(-distance / root2, distance / root2),
  Offset(-distance, 0),
  Offset(-distance * 0.95, distance * 0.31),
  Offset(-distance * 0.31, distance * 0.95),
];

Matcher offsetCloseTo(Offset expected, double tolerance) => predicate<Offset>(
  (actual) =>
      (actual.dx - expected.dx).abs() <= tolerance &&
      (actual.dy - expected.dy).abs() <= tolerance,
  'within $tolerance of $expected',
);

void main() {
  group('the removed region is the card clipped by the crease half-plane', () {
    test('every vertex is on the anchor\'s side, and the clip is the card', () {
      for (final size in [sheet, row]) {
        for (final distance in [40.0, 80.0, 120.0, 200.0]) {
          for (final travel in inwardTravels(distance)) {
            final fold = PaperFold.forTravel(size: size, travel: travel);
            expectValidFold(fold, 'on $size after $travel');
          }
        }

        for (var x = -200.0; x <= size.width + 200; x += size.width / 5) {
          for (var y = -200.0; y <= size.height + 200; y += size.height / 5) {
            expectValidFold(
              PaperFold(size: size, foldedCorner: Offset(x, y)),
              'on $size at a raw corner ($x, $y)',
            );
          }
        }
      }
    });

    test('the crease is the perpendicular bisector of the corner travel', () {
      const folded = <Offset>[
        Offset(300, 60),
        Offset(320, 30),
        Offset(290, 50),
        Offset(200, 150),
      ];
      for (final corner in folded) {
        final fold = PaperFold(size: row, foldedCorner: corner);
        final midpoint = (fold.corner + fold.foldedCorner) / 2;
        expect(
          fold.midpoint,
          offsetCloseTo(midpoint, 1e-9),
          reason: 'the crease misses the midpoint at $corner',
        );
        final along = fold.foldedCorner - fold.corner;
        final across = fold.crease.to - fold.crease.from;
        expect(
          along.dx * across.dx + along.dy * across.dy,
          closeTo(0, 1e-9),
          reason: 'the crease is not perpendicular at $corner',
        );
        expectValidFold(fold, 'at $corner');
      }
    });

    test(
      'the crease endpoints are derived from the corner travel, by hand',
      () {
        final fold = PaperFold(size: row, foldedCorner: const Offset(290, 50));
        expect(
          fold.crease.from,
          offsetCloseTo(const Offset(325 - 1250 / 70, 0), 1e-6),
        );
        expect(
          fold.crease.to,
          offsetCloseTo(const Offset(360, 25 + 2450 / 50), 1e-6),
        );
        expect(fold.crease.from.dx, closeTo(307.142857, 1e-6));
        expect(fold.crease.to.dy, closeTo(74, 1e-9));
      },
    );
  });

  group('a straight-down corner is an ordinary direction', () {
    test('the corner straight below the anchor folds instead of dividing', () {
      final down = PaperFold(
        size: sheet,
        foldedCorner: Offset(sheet.width, 60),
      );
      expect(
        down.foldedCorner,
        offsetCloseTo(const Offset(311.2096, 60), 1e-3),
      );
      expect(
        down.foldedCorner.dx,
        closeTo(sheet.width - restingLegOf(sheet), 1e-9),
      );
      expect(down.foldedCorner.dy, 60);
      for (final point in [down.foldedCorner, down.midpoint]) {
        expect(point.dx.isFinite && point.dy.isFinite, isTrue);
      }

      expect(down.crease.from, offsetCloseTo(const Offset(298.7123, 0), 1e-3));
      expect(down.crease.to, offsetCloseTo(const Offset(360, 49.8375), 1e-3));
      expect(down.removedRegion, hasLength(3));
      expect(down.foldArea, closeTo(61.2877 * 49.8375 / 2, 1e-2));
      expectValidFold(down, 'with the corner straight below the anchor');
    });

    test('a downward travel keeps growing the fold, and never divides', () {
      var previous = PaperFold.resting(sheet);
      var previousArea = previous.foldArea;
      for (final distance in [20.0, 40.0, 60.0, 90.0, 120.0, 135.0]) {
        final fold = PaperFold.forTravel(
          size: sheet,
          travel: Offset(0, distance),
        );
        final reason = 'at a $distance-pixel downward travel';
        expectValidFold(fold, reason);
        expect(
          fold.foldedCorner.dy,
          closeTo(SynapsePaper.restingCorner(sheet).dy + distance, 1e-6),
          reason: '$reason: the corner did not follow the finger',
        );
        expect(
          fold.foldArea,
          greaterThan(previousArea),
          reason: '$reason: the fold stopped growing',
        );
        expect(
          (fold.crease.from - previous.crease.from).distance +
              (fold.crease.to - previous.crease.to).distance,
          greaterThan(0),
          reason: '$reason: the crease did not move',
        );
        previous = fold;
        previousArea = fold.foldArea;
      }
    });
  });

  group('straight left, straight right and diagonal drags all respond', () {
    test(
      'leftward, rightward and diagonal drags move and rotate the crease',
      () {
        for (final direction in <String, Offset>{
          'down': const Offset(0, 1),
          'down-left': Offset(-1 / root2, 1 / root2),
          'left': const Offset(-1, 0),
          'shallow-left': Offset(-0.95, 0.31),
        }.entries) {
          var previous = PaperFold.resting(sheet);
          for (final distance in [30.0, 60.0, 90.0, 120.0, 150.0]) {
            final fold = PaperFold.forTravel(
              size: sheet,
              travel: direction.value * distance,
            );
            final reason = 'dragging ${direction.key} by $distance';
            expectValidFold(fold, reason);
            expect(
              fold.foldedCorner,
              isNot(offsetCloseTo(previous.foldedCorner, 1e-9)),
              reason: '$reason: the corner froze',
            );
            expect(
              (fold.crease.from - previous.crease.from).distance +
                  (fold.crease.to - previous.crease.to).distance,
              greaterThan(0),
              reason: '$reason: the crease froze',
            );
            expect(
              (fold.foldArea - previous.foldArea).abs(),
              greaterThan(0),
              reason: '$reason: the removed region froze',
            );
            previous = fold;
          }
        }
      },
    );

    test('a rightward drag retracts a fold, and rests from rest', () {
      final resting = PaperFold.resting(sheet);
      var previous = PaperFold.forTravel(
        size: sheet,
        travel: const Offset(-90, 0),
      );
      expect(previous.isResting, isFalse);
      for (final distance in [70.0, 50.0, 30.0, 10.0, 0.0]) {
        final fold = PaperFold.forTravel(
          size: sheet,
          travel: Offset(-distance, 0),
        );
        final reason = 'retracting to a $distance-pixel leftward travel';
        expectValidFold(fold, reason);
        expect(
          fold.foldedCorner.dx,
          greaterThan(previous.foldedCorner.dx),
          reason: '$reason: a rightward move did not retract the fold',
        );
        previous = fold;
      }

      for (final travel in [
        const Offset(20, 0),
        const Offset(60, 0),
        const Offset(1000, 0),
      ]) {
        final fold = PaperFold.forTravel(size: sheet, travel: travel);
        expect(
          fold.foldedCorner,
          offsetCloseTo(resting.foldedCorner, 1e-9),
          reason: 'a $travel drag from rest was not the resting fold',
        );
        expect(
          fold.crease.from,
          offsetCloseTo(resting.crease.from, 1e-9),
          reason: 'a $travel drag from rest moved the resting crease',
        );
        expect(
          fold.crease.to,
          offsetCloseTo(resting.crease.to, 1e-9),
          reason: 'a $travel drag from rest moved the resting crease',
        );
      }
    });
  });

  group('the edge transition', () {
    test('the crease leaves the right edge for the bottom without a stall', () {
      final before = PaperFold.forTravel(
        size: sheet,
        travel: const Offset(-92, 0),
      );
      final after = PaperFold.forTravel(
        size: sheet,
        travel: const Offset(-94, 0),
      );
      for (final fold in [before, after]) {
        expectValidFold(fold, 'across the transition');
      }

      expect(before.removedRegion, hasLength(3));
      expect(before.crease.from.dy, closeTo(0, 1e-9));
      expect(before.crease.to.dx, closeTo(sheet.width, 1e-9));
      expect(before.crease.to.dy, closeTo(227.5, 0.1));

      expect(after.removedRegion, hasLength(4));
      expect(after.crease.from.dy, closeTo(0, 1e-9));
      expect(after.crease.to.dy, closeTo(sheet.height, 1e-9));
      expect(after.crease.to.dx, closeTo(358.9, 0.1));

      for (final fold in [before, after]) {
        expect(isConvex(fold.removedRegion), isTrue);
        expect(coversItsOwnArea(fold.removedRegion), isTrue);
        expect(fold.flapRegion, [
          for (final p in fold.removedRegion) fold.reflectionOf(p),
        ]);
      }

      expect(
        (after.crease.to - before.crease.to).distance,
        greaterThan(1),
        reason: 'the crease stalled at the transition',
      );
      expect(after.foldArea, greaterThan(before.foldArea));
    });

    test('a downward drag crosses the left edge the same way', () {
      final before = PaperFold.forTravel(
        size: sheet,
        travel: const Offset(0, 128),
      );
      final after = PaperFold.forTravel(
        size: sheet,
        travel: const Offset(0, 136),
      );
      expect(before.removedRegion, hasLength(3));
      expect(before.crease.from.dx, greaterThan(0));
      expect(after.removedRegion, hasLength(4));
      expect(after.crease.from.dx, closeTo(0, 1e-6));
      expect(after.crease.to.dx, closeTo(sheet.width, 1e-6));
      expect(after.foldArea, greaterThan(before.foldArea));
      for (final fold in [before, after]) {
        expectValidFold(fold, 'across the left edge');
      }
    });
  });

  group('tiling and attachment across a sweep', () {
    test(
      'the flap is the removed region, inside the painter\'s own region',
      () {
        double bottomOf(PaperFold fold) =>
            fold.size.height + SynapsePaper.cardHeight;
        for (final (size, distances) in <(Size, List<double>)>[
          (sheet, [30.0, 60.0, 90.0, 120.0]),
          (row, [30.0, 60.0, 90.0]),
        ]) {
          for (final distance in distances) {
            for (final travel in inwardTravels(distance)) {
              final fold = PaperFold.forTravel(size: size, travel: travel);
              final reason = 'on $size after $travel';
              for (final point in fold.removedRegion) {
                expect(
                  point.dx >= -1e-6 &&
                      point.dx <= size.width + 1e-6 &&
                      point.dy >= -1e-6 &&
                      point.dy <= size.height + 1e-6,
                  isTrue,
                  reason:
                      '$reason: the removed region left the sheet at $point',
                );
              }
              for (final point in fold.flapRegion) {
                expect(
                  point.dx >= -1e-6 && point.dx <= size.width + 1e-6,
                  isTrue,
                  reason: '$reason: the flap left the column at $point',
                );
                expect(
                  point.dy >= -1e-6 && point.dy <= bottomOf(fold) + 1e-6,
                  isTrue,
                  reason: '$reason: the flap ran past the layer at $point',
                );
              }

              expect(
                fold.foldedArea(size),
                lessThanOrEqualTo(fold.foldArea + 1e-6),
                reason: '$reason: the drawn flap is larger than the region',
              );
            }
          }
        }
      },
    );

    test('the fold grows monotonically along a drag, and tiles the card', () {
      for (final direction in <String, Offset>{
        'down': const Offset(0, 1),
        'down-left': Offset(-1 / root2, 1 / root2),
        'left': const Offset(-1, 0),
        'shallow-left': Offset(-0.95, 0.31),
      }.entries) {
        var previousArea = 0.0;
        for (var distance = 20.0; distance <= 500; distance += 20) {
          final fold = PaperFold.forTravel(
            size: sheet,
            travel: direction.value * distance,
          );
          final reason = 'dragging ${direction.key} by $distance';
          expect(
            fold.foldArea,
            greaterThanOrEqualTo(previousArea - 1e-6),
            reason: '$reason: the removed region shrank',
          );

          expect(
            fold.foldArea + (sheet.width * sheet.height - fold.foldArea),
            closeTo(sheet.width * sheet.height, 1e-9),
            reason: reason,
          );
          expect(
            polygonArea(fold.flapRegion),
            closeTo(fold.foldArea, 1e-6),
            reason: '$reason: the flap is not the region removed',
          );
          previousArea = fold.foldArea;
        }
      }
    });
  });

  group('the bounds', () {
    test('the resting floor holds in every direction', () {
      final leg = restingLegOf(sheet);
      expect(
        leg / root2,
        closeTo(SynapsePaper.restingFold(sheet.height), 1e-9),
        reason: 'the resting floor and the resting leg disagree',
      );
      for (var x = -400.0; x <= 800; x += 40) {
        for (var y = -400.0; y <= 800; y += 40) {
          final fold = PaperFold(size: sheet, foldedCorner: Offset(x, y));
          final midpoint = fold.midpoint;
          final distance = (midpoint - fold.corner).distance;
          expect(
            distance,
            greaterThanOrEqualTo(SynapsePaper.restingFold(sheet.height) - 1e-6),
            reason: 'the crease left the floor at a raw corner ($x, $y)',
          );

          expect(
            midpoint.dx,
            lessThanOrEqualTo(sheet.width - leg / 2 + 1e-6),
            reason: 'the midpoint moved right of the resting one at ($x, $y)',
          );
          expect(
            midpoint.dy,
            greaterThanOrEqualTo(leg / 2 - 1e-6),
            reason: 'the midpoint moved above the resting one at ($x, $y)',
          );
          expectValidFold(fold, 'clamped from a raw corner ($x, $y)');
        }
      }
      final resting = PaperFold.resting(sheet);
      expect(
        (resting.midpoint - resting.corner).distance,
        closeTo(SynapsePaper.restingFold(sheet.height), 1e-9),
        reason: 'rest is not on the floor',
      );
    });

    test('an outward drag is the resting fold, exactly', () {
      final resting = PaperFold.resting(sheet);
      for (final travel in [
        const Offset(0, -1),
        const Offset(0, -60),
        const Offset(60, 0),
        const Offset(60, -60),
        const Offset(0, -1000),
        const Offset(1000, 0),
        const Offset(1000, -1000),
      ]) {
        final fold = PaperFold.forTravel(size: sheet, travel: travel);
        expect(
          fold.foldedCorner,
          offsetCloseTo(resting.foldedCorner, 1e-9),
          reason: 'a $travel drag did not return to the resting corner',
        );
        expect(
          fold.crease.from,
          offsetCloseTo(resting.crease.from, 1e-9),
          reason: 'a $travel drag moved the resting crease',
        );
        expect(
          fold.crease.to,
          offsetCloseTo(resting.crease.to, 1e-9),
          reason: 'a $travel drag moved the resting crease',
        );
        expect(fold.isResting, isTrue, reason: 'a $travel drag left a fold');
      }
    });

    test(
      'the ceiling is the crease reaching the corner opposite the anchor',
      () {
        for (final direction in <String, Offset>{
          'down': const Offset(0, 1),
          'down-left': Offset(-1 / root2, 1 / root2),
          'left': const Offset(-1, 0),
          'shallow-left': Offset(-0.95, 0.31),
        }.entries) {
          final far = PaperFold.forTravel(
            size: sheet,
            travel: direction.value * 10000,
          );
          final further = PaperFold.forTravel(
            size: sheet,
            travel: direction.value * 20000,
          );
          final reason = 'at the ceiling of a ${direction.key} drag';
          expect(
            far.foldArea,
            closeTo(sheet.width * sheet.height, 1e-6),
            reason: '$reason: the removed region is not the whole card',
          );

          final farCorner = Offset(0, sheet.height);
          final distance =
              ((farCorner - far.midpoint).dx * far.travel.dx +
                      (farCorner - far.midpoint).dy * far.travel.dy)
                  .abs() /
              far.travel.distance;
          expect(
            distance,
            lessThan(1e-6),
            reason: '$reason: the crease does not reach the far corner',
          );

          expect(
            (far.midpoint - (anchorOf(sheet) + centreFromAnchor(sheet)))
                .distance,
            closeTo(halfDiagonalOf(sheet), 1e-6),
            reason: '$reason: the midpoint is not on the ceiling circle',
          );
          expect(
            further.foldedCorner,
            offsetCloseTo(far.foldedCorner, 1e-6),
            reason: '$reason: the fold kept moving past its end state',
          );
        }
      },
    );

    test('the approach to the ceiling is smooth, not a freeze', () {
      final t = sheet.width / 2 - restingLegOf(sheet) / 2;
      final y = restingLegOf(sheet) / 2 - sheet.height / 2;
      final ceilingTravel =
          2 *
          (-math.sqrt(halfDiagonalOf(sheet) * halfDiagonalOf(sheet) - y * y) -
              t);
      expect(ceilingTravel, closeTo(-698, 1));
      var previous = PaperFold.forTravel(
        size: sheet,
        travel: Offset(ceilingTravel + 200, 0),
      );
      expect(
        previous.foldArea,
        greaterThan(PaperFold.resting(sheet).foldArea),
        reason: 'the sweep began before the fold had started',
      );
      var reachedWholeCard = false;
      for (var step = 1; step <= 12; step++) {
        final fold = PaperFold.forTravel(
          size: sheet,
          travel: Offset(ceilingTravel + 200 - 25.0 * step, 0),
        );
        if (previous.foldArea < sheet.width * sheet.height - 1e-6) {
          expect(
            fold.foldArea,
            greaterThan(previous.foldArea),
            reason:
                'the fold froze ${25 * step} pixels short of the ceiling '
                '(${previous.foldArea} then ${fold.foldArea})',
          );
        } else {
          reachedWholeCard = true;
          expect(
            fold.foldArea,
            closeTo(sheet.width * sheet.height, 1e-6),
            reason: 'the fold left its end state',
          );
        }
        previous = fold;
      }
      expect(
        reachedWholeCard,
        isTrue,
        reason: 'the sweep never reached the whole card',
      );

      final at = PaperFold.forTravel(
        size: sheet,
        travel: Offset(ceilingTravel, 0),
      );
      final past = PaperFold.forTravel(
        size: sheet,
        travel: Offset(ceilingTravel - 500, 0),
      );
      expect(at.foldArea, closeTo(sheet.width * sheet.height, 1e-6));
      expect(past.foldedCorner, offsetCloseTo(at.foldedCorner, 1e-6));
    });
  });

  group('the triangle model\'s cap cannot see this range', () {
    Offset cappedCorner(Offset corner, Size size) =>
        Offset(math.max(corner.dx, size.width - size.height), corner.dy);

    test('the straight-left range fails under the cap, with numbers', () {
      final resting = SynapsePaper.restingCorner(sheet);
      final travels = [
        const Offset(-100, 0),
        const Offset(-200, 0),
        const Offset(-300, 0),
        const Offset(-400, 0),
      ];
      final corners = [
        for (final travel in travels)
          PaperFold.forTravel(size: sheet, travel: travel).foldedCorner,
      ];

      for (var i = 1; i < corners.length; i++) {
        expect(
          corners[i].dx,
          lessThan(corners[i - 1].dx - 50),
          reason: 'the leftward range froze at step $i: $corners',
        );
      }
      expect(corners.last.dx, closeTo(resting.dx - 400, 1e-6));
      expect(corners.last.dx, closeTo(-88.8, 1e-1));

      final capped = [
        for (final travel in travels) cappedCorner(resting + travel, sheet),
      ];
      expect(capped[1].dx, closeTo(130, 1e-9));
      expect(
        capped[2].dx,
        closeTo(capped[1].dx, 1e-9),
        reason: 'the cap did not freeze the corner',
      );
      expect(capped[3].dx, closeTo(capped[2].dx, 1e-9));
      expect(
        corners[3].dx,
        lessThan(capped[3].dx - 200),
        reason: 'the new model is not beyond the cap',
      );
    });

    test('the diagonal range fails under the cap, with numbers', () {
      final resting = SynapsePaper.restingCorner(sheet);

      final diagonal = Offset(-1 / root2, 1 / root2);
      final corner = PaperFold.forTravel(
        size: sheet,
        travel: diagonal * 400,
      ).foldedCorner;
      expect(corner.dx, closeTo(resting.dx - 400 / root2, 1e-6));
      expect(corner.dx, closeTo(28.4, 1e-1));
      expect(corner.dx, lessThan(sheet.width - sheet.height));

      final cappedDiagonal = cappedCorner(resting + diagonal * 400, sheet);
      final cappedLeft = cappedCorner(resting + const Offset(-400, 0), sheet);
      expect(cappedDiagonal.dx, closeTo(cappedLeft.dx, 1e-9));
      expect(cappedDiagonal.dx, closeTo(130, 1e-9));

      expect(cappedDiagonal.dy, closeTo(resting.dy + 400 / root2, 1e-6));

      final further = PaperFold.forTravel(
        size: sheet,
        travel: diagonal * 500,
      ).foldedCorner;
      expect(further.dx, lessThan(corner.dx - 50));
    });
  });

  group('the resting card reproduces today\'s corner', () {
    test('the resting corner and crease are the values the old model drew', () {
      final resting = PaperFold.resting(sheet);
      final leg = restingLegOf(sheet);
      expect(
        resting.foldedCorner,
        offsetCloseTo(Offset(sheet.width - leg, leg), 1e-9),
      );
      expect(
        resting.crease.from,
        offsetCloseTo(Offset(sheet.width - leg, 0), 1e-9),
      );
      expect(resting.crease.to, offsetCloseTo(Offset(sheet.width, leg), 1e-9));
      expect(resting.travel, offsetCloseTo(Offset(-leg, leg), 1e-9));
      expect(resting.removedRegion, hasLength(3));
      expect(
        resting.foldArea,
        closeTo(
          SynapsePaper.restingFold(sheet.height) *
              SynapsePaper.restingFold(sheet.height),
          1e-9,
        ),
      );
      expect(resting.isResting, isTrue);
      expect(resting.isAttached, isTrue);
      expect(resting.isSimple, isTrue);
      expect(resting.foldedArea(sheet), closeTo(resting.foldArea, 1e-9));
      expectValidFold(resting, 'at rest');
    });

    test('a press at the corner folds nothing extra', () {
      final resting = PaperFold.resting(sheet);
      for (final travel in [
        Offset.zero,
        const Offset(0, -5),
        const Offset(5, 0),
        const Offset(5, -5),
      ]) {
        expect(
          PaperFold.forTravel(size: sheet, travel: travel).foldedCorner,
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
        final fold = PaperFold.forTravel(size: sheet, travel: travel);
        expect(
          fold.foldedCorner,
          offsetCloseTo(resting + travel, 1e-9),
          reason: 'the fold depended on something other than the travel',
        );
        expectValidFold(fold, 'at $travel');
      }
    });

    test('an interrupted return carries on from where it had reached', () {
      final halfway = Offset(sheet.width - 80, 120);
      final fold = PaperFold.forTravel(
        size: sheet,
        travel: Offset.zero,
        foldedCorner: halfway,
      );
      expect(fold.foldedCorner, offsetCloseTo(halfway, 1e-9));
      expect(
        PaperFold.forTravel(
          size: sheet,
          travel: const Offset(-60, 0),
          foldedCorner: halfway,
        ).foldedCorner,
        offsetCloseTo(halfway + const Offset(-60, 0), 1e-9),
      );
    });

    test('a direction reversal moves the fold continuously, with no snap', () {
      final resting = SynapsePaper.restingCorner(sheet);

      final path = <Offset>[
        const Offset(0, 60),
        const Offset(-80, 60),
        const Offset(-80, 20),
        const Offset(-80, -20),
        const Offset(-40, -60),
        const Offset(0, -80),
      ];
      var previous = PaperFold.resting(sheet);
      for (final travel in path) {
        final fold = PaperFold.forTravel(size: sheet, travel: travel);
        final reason = 'at $travel';
        expectValidFold(fold, reason);

        expect(
          (fold.foldedCorner - previous.foldedCorner).distance,
          lessThanOrEqualTo(
            (travel - (previous.foldedCorner - resting)).distance + 1e-6,
          ),
          reason: '$reason: the fold jumped rather than following the finger',
        );

        expect(fold.flapRegion, [
          for (final p in fold.removedRegion) fold.reflectionOf(p),
        ], reason: '$reason: the flap came away from the region');
        expect(
          fold.sideOfCrease(fold.corner) * fold.sideOfCrease(fold.foldedCorner),
          lessThan(0),
          reason: '$reason: the corner and its image are on the same side',
        );
        previous = fold;
      }

      expect(previous.isResting, isTrue);
      expect(
        previous.crease.to,
        offsetCloseTo(PaperFold.resting(sheet).crease.to, 1e-9),
      );
    });
  });
}
