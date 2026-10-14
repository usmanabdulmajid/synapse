library;

import 'package:flutter/material.dart';

import 'tokens/color_tokens.dart';
import 'tokens/seed.dart';

const String synapseTextFamily = 'Manrope';

abstract final class SynapseTheme {
  static final ColorScheme lightScheme = ColorScheme.fromSeed(
    seedColor: synapseSeed,
  );

  static final ColorScheme darkScheme = ColorScheme.fromSeed(
    seedColor: synapseSeed,
    brightness: Brightness.dark,
  );

  static final ThemeData light = _themeOf(lightScheme);

  static final ThemeData dark = _themeOf(darkScheme);

  static ThemeData _themeOf(ColorScheme scheme) => ThemeData(
    colorScheme: scheme,
    useMaterial3: true,

    fontFamily: synapseTextFamily,
    extensions: [SynapseColors.of(scheme)],
  );
}
