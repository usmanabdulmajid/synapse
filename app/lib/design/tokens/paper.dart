library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/painting.dart'
    show Color, Offset, Path, PathOperation, Radius, RRect, Size;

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
  static const double cardHeight = 210;

  static const double restingFoldRatio = 0.15;

  static double restingFold(double height) => height * restingFoldRatio;

  static double restingLeg(Size size) {
    final leg = _root2 * restingFold(size.height);
    final fit = math.min(size.width, size.height);
    return leg < fit ? leg : fit;
  }

  static Offset restingTravel(Size size) {
    final leg = restingLeg(size);
    return Offset(-leg, leg);
  }

  static Offset restingCorner(Size size) =>
      Offset(size.width, 0) + restingTravel(size);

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
  PaperFold({required this.size, required Offset foldedCorner})
    : foldedCorner = _clampFoldedCorner(foldedCorner, size);

  factory PaperFold.resting(Size size) =>
      PaperFold(size: size, foldedCorner: SynapsePaper.restingCorner(size));

  factory PaperFold.forTravel({
    required Size size,
    required Offset travel,
    Offset? foldedCorner,
  }) {
    final from = foldedCorner ?? SynapsePaper.restingCorner(size);
    return PaperFold(size: size, foldedCorner: from + travel);
  }

  final Size size;

  final Offset foldedCorner;

  Offset get corner => Offset(size.width, 0);

  Offset get travel => foldedCorner - corner;

  bool get isResting =>
      (foldedCorner - SynapsePaper.restingCorner(size)).distance <= 1e-9;

  PaperCrease get crease {
    final t = travel;
    final l2 = t.dx * t.dx + t.dy * t.dy;
    return PaperCrease(
      Offset(size.width + l2 / (2 * t.dx), 0),
      Offset(size.width, l2 / (2 * t.dy)),
    );
  }

  double get foldArea {
    final topLeg = size.width - crease.from.dx;
    final rightLeg = crease.to.dy;
    return topLeg * rightLeg / 2;
  }

  double foldedArea(Size against) {
    final inside = [foldedCorner, crease.from, crease.to].every(
      (point) =>
          point.dx >= -1e-9 &&
          point.dx <= against.width + 1e-9 &&
          point.dy >= -1e-9 &&
          point.dy <= against.height + 1e-9,
    );
    if (inside) return foldArea;
    return _clippedArea(against);
  }

  double _clippedArea(Size against) {
    final clipped = Path.combine(
      PathOperation.intersect,
      Path()..addRect(Offset.zero & against),
      Path()..addPolygon(_flapTriangle(), true),
    );
    final outline = <Offset>[];
    for (final metric in clipped.computeMetrics()) {
      const steps = 256;
      for (var step = 0; step <= steps; step++) {
        outline.add(
          metric.getTangentForOffset(metric.length * step / steps)!.position,
        );
      }
    }
    return _shoelace(outline);
  }

  static double _shoelace(List<Offset> points) {
    var sum = 0.0;
    for (var i = 0; i < points.length; i++) {
      final a = points[i];
      final b = points[(i + 1) % points.length];
      sum += a.dx * b.dy - b.dx * a.dy;
    }
    return sum.abs() / 2;
  }

  double sideOfCrease(Offset point) {
    final line = crease;
    final along = line.to - line.from;

    final normal = Offset(-along.dy, along.dx);
    return (point - line.from).dx * normal.dx +
        (point - line.from).dy * normal.dy;
  }

  Offset reflectionOf(Offset point) {
    final line = crease;
    final along = line.to - line.from;
    final lengthSquared = along.dx * along.dx + along.dy * along.dy;
    final onto = point - line.from;
    final projection =
        (onto.dx * along.dx + onto.dy * along.dy) / lengthSquared;
    final foot = line.from + along * projection;
    return foot * 2 - point;
  }

  bool get isAttached {
    final points = [corner, foldedCorner, crease.from, crease.to];
    return points.every(
      (point) =>
          point.dx >= -1e-9 &&
          point.dx <= size.width + 1e-9 &&
          point.dy >= -1e-9 &&
          point.dy <= size.height + 1e-9,
    );
  }

  bool get isSimple {
    final t = travel;
    return t.dx < 0 &&
        t.dy > 0 &&
        foldArea > 0 &&
        crease.from.dx >= -1e-9 &&
        crease.to.dy <= size.height + 1e-9;
  }

  Path bodyPath(Radius corner) {
    final silhouette = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, corner));
    return Path.combine(
      PathOperation.difference,
      silhouette,
      Path()..addPolygon(_removedTriangle(), true),
    );
  }

  Path flapPath(Radius corner) => Path()..addPolygon(_flapTriangle(), true);

  List<Offset> _removedTriangle() => [crease.from, corner, crease.to];

  List<Offset> _flapTriangle() => [crease.from, foldedCorner, crease.to];

  static Offset _clampFoldedCorner(Offset foldedCorner, Size size) {
    final w = size.width;
    final h = size.height;
    final a = SynapsePaper.restingLeg(size);
    final ty = foldedCorner.dy.clamp(a, math.min(h, w)).toDouble();
    final tx = foldedCorner.dx - w;
    final txsq = w * w - ty * ty;
    final tysq = h * h - (ty - h) * (ty - h);
    final txLow = math.max(-w, -math.sqrt(tysq < 0 ? 0.0 : tysq));
    final txHigh = math.min(-a, -w + math.sqrt(txsq < 0 ? 0.0 : txsq));
    final lower = math.min(txLow, txHigh);
    final upper = math.max(txLow, txHigh);
    final txc = tx.clamp(lower, upper).toDouble();
    return Offset(w + txc, ty);
  }
}

final double _root2 = math.sqrt(2);

@immutable
final class PaperCrease {
  const PaperCrease(this.from, this.to);

  final Offset from;

  final Offset to;
}
