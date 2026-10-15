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

  static const double foldTravelRatio = 0.45;

  static double foldTravelSpan(double width) =>
      _root2 * width * foldTravelRatio;

  static double restingFold(double height) => height * restingFoldRatio;

  static double maxFold(double width, double height) {
    final byWidth = width / 2;
    final byHeight = height / _root2;
    return byHeight < byWidth ? byHeight : byWidth;
  }

  static double foldProgress(double width, Offset travel) {
    final span = foldTravelSpan(width);
    if (span <= 0) return 0;
    return (((travel.dy - travel.dx) / _root2) / span).clamp(0.0, 1.0);
  }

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
  PaperFold({required this.size, required double fold})
    : fold = fold.clamp(
        SynapsePaper.restingFold(size.height),
        SynapsePaper.maxFold(size.width, size.height),
      );

  factory PaperFold.resting(Size size) =>
      PaperFold(size: size, fold: SynapsePaper.restingFold(size.height));

  factory PaperFold.forTravel({
    required Size size,
    required Offset travel,
    double? folded,
  }) {
    final from = folded ?? SynapsePaper.restingFold(size.height);
    final remaining = SynapsePaper.maxFold(size.width, size.height) - from;
    return PaperFold(
      size: size,
      fold: from + SynapsePaper.foldProgress(size.width, travel) * remaining,
    );
  }

  factory PaperFold.forPointer({required Size size, required Offset pointer}) {
    final travelled = ((size.width - pointer.dx) + pointer.dy) / _diagonal;
    final resting = SynapsePaper.restingFold(size.height);
    return PaperFold(
      size: size,
      fold: travelled < resting ? resting : travelled,
    );
  }

  final Size size;

  final double fold;

  Offset get corner => Offset(size.width, 0);

  Offset get foldedCorner => Offset(size.width - _root2 * fold, _root2 * fold);

  double get travel => _root2 * fold;

  PaperCrease get crease => PaperCrease(
    Offset(size.width - _root2 * fold, 0),
    Offset(size.width, _root2 * fold),
  );

  bool get isResting => fold <= SynapsePaper.restingFold(size.height) + 1e-9;

  double get foldArea => fold * fold;

  double foldedArea(Size against) {
    if (foldedCorner.dy <= against.height &&
        foldedCorner.dx >= 0 &&
        foldedCorner.dx <= against.width) {
      return foldArea;
    }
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

  bool get isSimple =>
      foldArea > 0 &&
      foldedCorner.dy < size.height &&
      foldedCorner.dx > 0 &&
      foldedCorner.dx <= size.width;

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

  List<Offset> _removedTriangle() => [
    Offset(size.width - _root2 * fold, 0),
    corner,
    Offset(size.width, _root2 * fold),
  ];

  List<Offset> _flapTriangle() => [
    reflectionOf(Offset(size.width - _root2 * fold, 0)),
    reflectionOf(corner),
    reflectionOf(Offset(size.width, _root2 * fold)),
  ];
}

final double _root2 = math.sqrt(2);

final double _diagonal = 2 * _root2;

@immutable
final class PaperCrease {
  const PaperCrease(this.from, this.to);

  final Offset from;

  final Offset to;
}
