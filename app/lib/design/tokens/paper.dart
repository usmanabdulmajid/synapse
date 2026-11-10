library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/painting.dart'
    show Color, Offset, Path, PathOperation, Radius, RRect, Size, TextDirection;

import 'color_tokens.dart';

extension PaperComposite on Color {
  Color over(Color backdrop) {
    final amount = a;
    return Color.from(
      alpha: 1,
      red: r * amount + backdrop.r * (1 - amount),
      green: g * amount + backdrop.g * (1 - amount),
      blue: b * amount + backdrop.b * (1 - amount),
    );
  }
}

abstract final class SynapsePaper {
  static const double cardHeight = 230;

  static const double restingFoldRatio = 0.15;

  static double restingFold(double height) => height * restingFoldRatio;

  static double restingLeg(Size size) {
    final leg = _root2 * restingFold(size.height);
    final fit = math.min(size.width, size.height);
    return leg < fit ? leg : fit;
  }

  static Offset restingTravel(
    Size size, {
    TextDirection textDirection = TextDirection.ltr,
  }) {
    final leg = restingLeg(size);
    return textDirection == TextDirection.rtl
        ? Offset(leg, leg)
        : Offset(-leg, leg);
  }

  static Offset restingCorner(
    Size size, {
    TextDirection textDirection = TextDirection.ltr,
  }) =>
      _anchor(size, textDirection) +
      restingTravel(size, textDirection: textDirection);

  static const double backLift = 0.06;

  static const double creaseOpacity = 0.16;

  static const double creaseWidth = 1;

  static const double creaseShadowOpacity = 0.07;

  static const double creaseShadowWidth = 3;

  static Color back(Color color, SynapseColors colors) =>
      colors.onSurface.withValues(alpha: backLift).over(color);

  static Color crease(Color color, SynapseColors colors) =>
      colors.onSurface.withValues(alpha: creaseOpacity).over(color);

  static Color creaseShadow(Color color, SynapseColors colors) => colors
      .onSurface
      .withValues(alpha: creaseShadowOpacity)
      .over(back(color, colors));
}

@immutable
final class PaperFold {
  PaperFold({
    required this.size,
    required Offset foldedCorner,
    this.textDirection = TextDirection.ltr,
  }) : foldedCorner = _clampFoldedCorner(foldedCorner, size, textDirection);

  factory PaperFold.resting(
    Size size, {
    TextDirection textDirection = TextDirection.ltr,
  }) => PaperFold(
    size: size,
    foldedCorner: SynapsePaper.restingCorner(
      size,
      textDirection: textDirection,
    ),
    textDirection: textDirection,
  );

  factory PaperFold.forTravel({
    required Size size,
    required Offset travel,
    Offset? foldedCorner,
    TextDirection textDirection = TextDirection.ltr,
  }) {
    final from =
        foldedCorner ??
        SynapsePaper.restingCorner(size, textDirection: textDirection);
    return PaperFold(
      size: size,
      foldedCorner: from + travel,
      textDirection: textDirection,
    );
  }

  final Size size;

  final TextDirection textDirection;

  final Offset foldedCorner;

  Offset get corner => _anchor(size, textDirection);

  Offset get farCorner => _farCorner(size, textDirection);

  Offset get travel => foldedCorner - corner;

  Offset get midpoint => corner + travel / 2;

  bool get isResting =>
      (foldedCorner -
              SynapsePaper.restingCorner(size, textDirection: textDirection))
          .distance <=
      1e-9;

  List<Offset> get removedRegion => _clipToHalfPlane(_cardCorners());

  List<Offset> get flapRegion => [
    for (final point in removedRegion) reflectionOf(point),
  ];

  PaperCrease get crease {
    final ends = _hinge();
    var from = ends.$1;
    var to = ends.$2;

    final along = to - from;
    final normal = Offset(-along.dy, along.dx);
    final anchorSide =
        (corner.dx - from.dx) * normal.dx + (corner.dy - from.dy) * normal.dy;
    if (anchorSide > 0) {
      final swap = from;
      from = to;
      to = swap;
    }
    return PaperCrease(from, to);
  }

  double get foldArea => _area(removedRegion);

  double foldedArea(Size against) => _area(_clipToRect(flapRegion, against));

  double sideOfCrease(Offset point) =>
      (point.dx - midpoint.dx) * travel.dx +
      (point.dy - midpoint.dy) * travel.dy;

  Offset reflectionOf(Offset point) {
    final lengthSquared = travel.distanceSquared;
    if (lengthSquared == 0) return point;
    final onto = point - midpoint;
    final projection =
        (onto.dx * travel.dx + onto.dy * travel.dy) / lengthSquared;
    return point - travel * (2 * projection);
  }

  bool get isAttached => _onCard(crease.from) && _onCard(crease.to);

  bool get isSimple =>
      travel.dx * (textDirection == TextDirection.rtl ? 1 : -1) > 0 &&
      travel.dy > 0 &&
      foldArea > 0 &&
      removedRegion.length >= 3;

  Path bodyPath(Radius corner) {
    final silhouette = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, corner));
    return Path.combine(
      PathOperation.difference,
      silhouette,
      Path()..addPolygon(removedRegion, true),
    );
  }

  Path flapPath(Radius corner) => Path()..addPolygon(flapRegion, true);

  List<Offset> _cardCorners() => [
    Offset.zero,
    Offset(size.width, 0),
    Offset(size.width, size.height),
    Offset(0, size.height),
  ];

  List<Offset> _clipToHalfPlane(List<Offset> polygon) {
    final clipped = <Offset>[];
    for (var i = 0; i < polygon.length; i++) {
      final a = polygon[i];
      final b = polygon[(i + 1) % polygon.length];
      final onA = sideOfCrease(a);
      final onB = sideOfCrease(b);
      if (onA <= 0) clipped.add(a);
      if ((onA < 0 && onB > 0) || (onA > 0 && onB < 0)) {
        clipped.add(a + (b - a) * (onA / (onA - onB)));
      }
    }
    return clipped;
  }

  (Offset, Offset) _hinge() {
    final corners = _cardCorners();
    final ends = <Offset>[];
    for (var i = 0; i < corners.length; i++) {
      final a = corners[i];
      final b = corners[(i + 1) % corners.length];
      final onA = sideOfCrease(a);
      final onB = sideOfCrease(b);
      if (onA == 0) {
        ends.add(a);
        continue;
      }
      if (onB == 0) {
        ends.add(b);
        continue;
      }
      if (onA.sign == onB.sign) continue;
      ends.add(a + (b - a) * (onA / (onA - onB)));
    }

    final distinct = <Offset>[];
    for (final end in ends) {
      if (!distinct.any((seen) => (seen - end).distance <= 1e-9)) {
        distinct.add(end);
      }
    }
    if (distinct.length >= 2) return (distinct.first, distinct[1]);

    var far = corners.first;
    for (final candidate in corners) {
      if (sideOfCrease(candidate) > sideOfCrease(far)) far = candidate;
    }
    return (distinct.isEmpty ? far : distinct.first, far);
  }

  bool _onCard(Offset point) =>
      point.dx >= -1e-9 &&
      point.dx <= size.width + 1e-9 &&
      point.dy >= -1e-9 &&
      point.dy <= size.height + 1e-9;

  static double _area(List<Offset> points) {
    var sum = 0.0;
    for (var i = 0; i < points.length; i++) {
      final a = points[i];
      final b = points[(i + 1) % points.length];
      sum += a.dx * b.dy - b.dx * a.dy;
    }
    return sum.abs() / 2;
  }

  static List<Offset> _clipToRect(List<Offset> polygon, Size against) {
    var result = polygon;
    for (final side in <double Function(Offset)>[
      (point) => -point.dx,
      (point) => point.dx - against.width,
      (point) => -point.dy,
      (point) => point.dy - against.height,
    ]) {
      if (result.isEmpty) return result;
      final clipped = <Offset>[];
      for (var i = 0; i < result.length; i++) {
        final a = result[i];
        final b = result[(i + 1) % result.length];
        final onA = side(a);
        final onB = side(b);
        if (onA <= 0) clipped.add(a);
        if ((onA < 0 && onB > 0) || (onA > 0 && onB < 0)) {
          clipped.add(a + (b - a) * (onA / (onA - onB)));
        }
      }
      result = clipped;
    }
    return result;
  }

  static Offset _clampFoldedCorner(
    Offset foldedCorner,
    Size size,
    TextDirection textDirection,
  ) {
    final anchor = _anchor(size, textDirection);
    final leg = SynapsePaper.restingLeg(size);
    if (leg <= 0 || size.isEmpty) {
      return SynapsePaper.restingCorner(size, textDirection: textDirection);
    }

    final halfLeg = leg / 2;
    final raw = (foldedCorner - anchor) / 2;
    var offset = Offset(
      textDirection == TextDirection.rtl
          ? (raw.dx > halfLeg ? raw.dx : halfLeg)
          : (raw.dx < -halfLeg ? raw.dx : -halfLeg),
      raw.dy > halfLeg ? raw.dy : halfLeg,
    );

    final restingOffset =
        SynapsePaper.restingTravel(size, textDirection: textDirection) / 2;
    final drag = offset - restingOffset;
    final reach = drag.distance;
    if (reach == 0) {
      return SynapsePaper.restingCorner(size, textDirection: textDirection);
    }

    final far = _farCorner(size, textDirection);
    final centre = (anchor + far) / 2;
    final radius = (far - anchor).distance / 2;
    final fromCentre = anchor + restingOffset - centre;
    final a = reach * reach;
    final b = 2 * (fromCentre.dx * drag.dx + fromCentre.dy * drag.dy);
    final c = fromCentre.distanceSquared - radius * radius;
    final discriminant = b * b - 4 * a * c;
    if (discriminant > 0) {
      final exit = (-b + math.sqrt(discriminant)) / (2 * a);
      if (exit < 1) offset = restingOffset + drag * exit;
    }
    return anchor + offset * 2;
  }
}

Offset _anchor(Size size, TextDirection textDirection) =>
    textDirection == TextDirection.rtl ? Offset.zero : Offset(size.width, 0);

Offset _farCorner(Size size, TextDirection textDirection) =>
    textDirection == TextDirection.rtl
    ? Offset(size.width, size.height)
    : Offset(0, size.height);

final double _root2 = math.sqrt(2);

@immutable
final class PaperCrease {
  const PaperCrease(this.from, this.to);

  final Offset from;

  final Offset to;
}
