library;

import 'package:flutter/foundation.dart';

@immutable
final class ScaleStep {
  const ScaleStep(this.name, this.value);

  final String name;

  final double value;
}

@immutable
final class TokenScale {
  const TokenScale({
    required this.name,
    required this.steps,
    this.ordered = true,
  });

  final String name;

  final List<ScaleStep> steps;

  final bool ordered;
}

abstract final class SynapseSpacing {
  static const double none = 0;

  static const double xs = 4;

  static const double sm = 8;

  static const double md = 12;

  static const double lg = 16;

  static const double xl = 20;

  static const double xxl = 24;

  static const double xxxl = 28;

  static const double huge = 32;

  static const List<ScaleStep> steps = [
    ScaleStep('none', none),
    ScaleStep('xs', xs),
    ScaleStep('sm', sm),
    ScaleStep('md', md),
    ScaleStep('lg', lg),
    ScaleStep('xl', xl),
    ScaleStep('xxl', xxl),
    ScaleStep('xxxl', xxxl),
    ScaleStep('huge', huge),
  ];
}

abstract final class SynapseRadius {
  static const double none = 0;

  static const double xs = 2;

  static const double sm = 4;

  static const double md = 8;

  static const double lg = 12;

  static const double xl = 14;

  static const double xxl = 16;

  static const double xxxl = 28;

  static const double full = 999;

  static const List<ScaleStep> steps = [
    ScaleStep('none', none),
    ScaleStep('xs', xs),
    ScaleStep('sm', sm),
    ScaleStep('md', md),
    ScaleStep('lg', lg),
    ScaleStep('xl', xl),
    ScaleStep('xxl', xxl),
    ScaleStep('xxxl', xxxl),
    ScaleStep('full', full),
  ];
}

abstract final class SynapseTypeScale {
  static const double xs = 11;

  static const double sm = 12;

  static const double md = 14;

  static const double lg = 16;

  static const double xl = 20;

  static const double xxl = 24;

  static const double xxxl = 32;

  static const List<ScaleStep> steps = [
    ScaleStep('xs', xs),
    ScaleStep('sm', sm),
    ScaleStep('md', md),
    ScaleStep('lg', lg),
    ScaleStep('xl', xl),
    ScaleStep('xxl', xxl),
    ScaleStep('xxxl', xxxl),
  ];
}

abstract final class SynapseSizing {
  static const double glyphSm = 16;

  static const double glyphMd = 24;

  static const double glyphLg = 48;

  static const double controlSm = 32;

  static const double controlMd = 40;

  static const double controlLg = 48;

  static const double barSm = 56;

  static const double barLg = 64;

  static const double tapTargetMin = 48;

  static const double toolbarHeight = controlLg + 2 * SynapseSpacing.xs;

  static const double toolbarKey = tapTargetMin;

  static const double fieldSm = 160;

  static const double imageMax = 480;

  static const double selectionIndicator = 32;

  static const double selectionIndicatorInner = 20;

  static const double selectionIndicatorGlyph = 18;

  static const double selectionIndicatorRing = 1.5;

  static const double readingWidth = 720;

  static const List<ScaleStep> steps = [
    ScaleStep('glyphSm', glyphSm),
    ScaleStep('glyphMd', glyphMd),
    ScaleStep('glyphLg', glyphLg),
    ScaleStep('controlSm', controlSm),
    ScaleStep('controlMd', controlMd),
    ScaleStep('controlLg', controlLg),
    ScaleStep('barSm', barSm),
    ScaleStep('barLg', barLg),
    ScaleStep('tapTargetMin', tapTargetMin),
    ScaleStep('toolbarHeight', toolbarHeight),
    ScaleStep('toolbarKey', toolbarKey),
    ScaleStep('fieldSm', fieldSm),
    ScaleStep('imageMax', imageMax),
    ScaleStep('selectionIndicator', selectionIndicator),
    ScaleStep('selectionIndicatorInner', selectionIndicatorInner),
    ScaleStep('selectionIndicatorGlyph', selectionIndicatorGlyph),
    ScaleStep('selectionIndicatorRing', selectionIndicatorRing),
    ScaleStep('readingWidth', readingWidth),
  ];
}

abstract final class SynapseScales {
  static const TokenScale spacing = TokenScale(
    name: 'spacing',
    steps: SynapseSpacing.steps,
  );

  static const TokenScale radius = TokenScale(
    name: 'radius',
    steps: SynapseRadius.steps,
  );

  static const TokenScale type = TokenScale(
    name: 'type',
    steps: SynapseTypeScale.steps,
  );

  static const TokenScale sizing = TokenScale(
    name: 'sizing',
    steps: SynapseSizing.steps,
    ordered: false,
  );

  static const List<TokenScale> all = [spacing, radius, type, sizing];
}
