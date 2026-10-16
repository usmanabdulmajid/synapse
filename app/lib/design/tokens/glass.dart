library;

import 'package:flutter/material.dart';

import 'color_tokens.dart';

enum GlassRole { bar, button }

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
  static const bool enabled = bool.fromEnvironment('synapse.glass');

  static const double _blurRadius = 8;

  static double blurRadius(GlassRole role) => _blurRadius;

  static const double _fillOpacityLightBar = 0.45;

  static const double _fillOpacityLightButton = 0.34;

  static const double _fillOpacityDarkBar = 0.4;

  static const double _fillOpacityDarkButton = 0.38;

  static double fillOpacityLight(GlassRole role) => switch (role) {
    GlassRole.bar => _fillOpacityLightBar,
    GlassRole.button => _fillOpacityLightButton,
  };

  static double fillOpacityDark(GlassRole role) => switch (role) {
    GlassRole.bar => _fillOpacityDarkBar,
    GlassRole.button => _fillOpacityDarkButton,
  };

  static const double tintOpacityLight = 0.12;

  static const double tintOpacityDark = 0.16;

  static const double borderOpacityLight = 0.45;

  static const double borderOpacityDark = 0.35;

  static const double highlightOpacityLight = 0.35;

  static const double highlightOpacityDark = 0.22;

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

  static GlassFill fill(ColorScheme scheme, GlassRole role) =>
      GlassFill(_translucent(_tinted(scheme), _fillOpacity(scheme, role)));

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

  static Color border(ColorScheme scheme) => _translucent(
    SynapseColors.of(scheme).outlineHairline,
    _borderOpacity(scheme),
  );

  static Color highlight(ColorScheme scheme) => _translucent(
    SynapseColors.of(scheme).onSurface,
    _highlightOpacity(scheme),
  );

  static double _fillOpacity(ColorScheme scheme, GlassRole role) =>
      _isDark(scheme) ? fillOpacityDark(role) : fillOpacityLight(role);

  static double _tintOpacity(ColorScheme scheme) =>
      _isDark(scheme) ? tintOpacityDark : tintOpacityLight;

  static double _borderOpacity(ColorScheme scheme) =>
      _isDark(scheme) ? borderOpacityDark : borderOpacityLight;

  static double _highlightOpacity(ColorScheme scheme) =>
      _isDark(scheme) ? highlightOpacityDark : highlightOpacityLight;

  static bool _isDark(ColorScheme scheme) =>
      scheme.brightness == Brightness.dark;

  static Color _translucent(Color color, double opacity) =>
      color.withValues(alpha: opacity);
}
