library;

import 'dart:ui' show Color;

abstract final class SynapseStateLayers {
  static const double hover = 0.04;

  static const double focus = 0.08;

  static const double pressed = 0.12;

  static const double selectionOuter = 0.10;

  static const double selectionRing = 0.55;

  static const double selectionInnerRing = 0.28;

  static const double selectionFill = 0.30;

  static Color over(Color base, double opacity) =>
      base.withValues(alpha: opacity);
}
