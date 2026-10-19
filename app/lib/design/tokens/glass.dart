library;

import 'package:flutter/material.dart';

import 'color_tokens.dart';

@immutable
final class GlassFill {
  const GlassFill(this.color);

  final Color color;

  Color over(Color backdrop) {
    final a = color.a;
    return Color.from(
      alpha: 1,
      red: color.r * a + backdrop.r * (1 - a),
      green: color.g * a + backdrop.g * (1 - a),
      blue: color.b * a + backdrop.b * (1 - a),
    );
  }
}

abstract final class SynapseGlass {
  static const double blurRadius = 24;

  static const double fillOpacityLight = 0.42;

  static const double fillOpacityDark = 0.45;

  static const double tintOpacityLight = 0.03;

  static const double tintOpacityDark = 0.08;

  static const double borderOpacityLight = 0.32;

  static const double borderOpacityDark = 0.2;

  static const double highlightOpacityLight = 0.55;

  static const double highlightOpacityDark = 0.32;

  static const double shadowOpacityLight = 0.08;

  static const double shadowOpacityDark = 0.28;

  static const double shadowBlur = 16;

  static const double shadowOffsetY = 3;

  static const Color specular = Color(0xFFFFFFFF);

  static const double hairline = 1;

  static const double ringInset = 1;

  static const double itemHeight = 48;

  static const double itemMinWidth = 44;

  static const double addButton = 52;

  static const double barPadding = 8;

  static const double barHeight = 64;

  static const double barWidth = 360;

  static const double itemPadding = 12;

  static const double gap = 12;

  static const double iconLabelGap = 8;

  static const double icon = 24;

  static const Color none = Color(0x00000000);

  static Color fillBase(ColorScheme scheme) => SynapseColors.of(scheme).surface;

  static Color fillTint(ColorScheme scheme) =>
      _translucent(SynapseColors.of(scheme).primary, _tintOpacity(scheme));

  static GlassFill fill(ColorScheme scheme) =>
      GlassFill(_translucent(_tinted(scheme), _fillOpacity(scheme)));

  static Color _tinted(ColorScheme scheme) {
    final base = fillBase(scheme);
    final tint = fillTint(scheme);
    final a = tint.a;
    return Color.from(
      alpha: 1,
      red: tint.r * a + base.r * (1 - a),
      green: tint.g * a + base.g * (1 - a),
      blue: tint.b * a + base.b * (1 - a),
    );
  }

  static Color border(ColorScheme scheme) =>
      _translucent(specular, _borderOpacity(scheme));

  static Color highlight(ColorScheme scheme) =>
      _translucent(specular, _highlightOpacity(scheme));

  static Color shadow(ColorScheme scheme) => _translucent(
    const Color(0xFF000000),
    _isDark(scheme) ? shadowOpacityDark : shadowOpacityLight,
  );

  static double _fillOpacity(ColorScheme scheme) =>
      _isDark(scheme) ? fillOpacityDark : fillOpacityLight;

  static double _tintOpacity(ColorScheme scheme) =>
      _isDark(scheme) ? tintOpacityDark : tintOpacityLight;

  static Color foreground(Brightness brightness) =>
      brightness == Brightness.dark
      ? const Color(0xFFFFFFFF)
      : const Color(0xFF000000);

  static double _borderOpacity(ColorScheme scheme) =>
      _isDark(scheme) ? borderOpacityDark : borderOpacityLight;

  static double _highlightOpacity(ColorScheme scheme) =>
      _isDark(scheme) ? highlightOpacityDark : highlightOpacityLight;

  static bool _isDark(ColorScheme scheme) =>
      scheme.brightness == Brightness.dark;

  static Color _translucent(Color color, double opacity) =>
      color.withValues(alpha: opacity);
}
