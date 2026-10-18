library;

import 'package:flutter/material.dart';

import 'scales.dart';

abstract final class SynapseNoteType {
  static const double titleStep = 1;

  static const double bodyLineHeight = 1.5;

  static const double titleLineHeight = 1.3;

  static const double bodyFontSize = SynapseTypeScale.lg;

  static TextStyle body(ThemeData theme) =>
      (theme.textTheme.bodyLarge ?? const TextStyle()).copyWith(
        fontSize: bodyFontSize,
        height: bodyLineHeight,
      );

  static double bodySize(ThemeData theme) => body(theme).fontSize!;

  static TextStyle title(ThemeData theme) => body(theme).copyWith(
    fontSize: bodySize(theme) + titleStep,
    fontWeight: FontWeight.w600,
    height: titleLineHeight,
  );

  static const double previewMarkerWidth = 20;

  static double lineHeight(TextStyle style) =>
      (style.fontSize ?? SynapseTypeScale.lg) *
      (style.height ?? bodyLineHeight);
}
