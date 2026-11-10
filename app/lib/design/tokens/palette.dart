library;

import 'package:flutter/material.dart';

import 'seed.dart';

abstract final class SynapsePaletteLight {
  static const Color canvas = Color(0xFFFAF7F0);

  static const Color surface = Color(0xFFF3EEE4);

  static const Color surfaceSoft = Color(0xFFEBE5D8);

  static const Color ink = Color(0xFF1B1A15);

  static const Color muted = Color(0xFF5C574A);

  static const Color hairline = Color(0xFFDED7C7);

  static const Color border = Color(0xFF847B69);

  static const Color primary = Color(0xFF2F5D4E);

  static const Color onPrimary = Color(0xFFFFFFFF);

  static const Color primaryContainer = Color(0xFFDCE7E0);

  static const Color onPrimaryContainer = Color(0xFF16302A);

  static const Color error = Color(0xFF8C2F2A);

  static const Color onError = Color(0xFFFFFFFF);

  static const Color errorContainer = Color(0xFFF7DDD9);

  static const Color onErrorContainer = Color(0xFF4A1512);

  static const Color inverseSurface = Color(0xFF1B1A15);

  static const Color onInverseSurface = Color(0xFFFAF7F0);
}

abstract final class SynapsePaletteDark {
  static const Color canvas = Color(0xFF121210);

  static const Color surface = Color(0xFF1B1A17);

  static const Color surfaceSoft = Color(0xFF23221E);

  static const Color ink = Color(0xFFEAE6DC);

  static const Color muted = Color(0xFFA8A291);

  static const Color hairline = Color(0xFF33312B);

  static const Color border = Color(0xFF787160);

  static const Color primary = Color(0xFF9CC6B3);

  static const Color onPrimary = Color(0xFF10221C);

  static const Color primaryContainer = Color(0xFF24443A);

  static const Color onPrimaryContainer = Color(0xFFC6E3D5);

  static const Color error = Color(0xFFF0A8A2);

  static const Color onError = Color(0xFF2A0F0C);

  static const Color errorContainer = Color(0xFF4A2320);

  static const Color onErrorContainer = Color(0xFFF7D9D5);

  static const Color inverseSurface = Color(0xFFEAE6DC);

  static const Color onInverseSurface = Color(0xFF1B1A15);
}

abstract final class SynapseSurfaceRampLight {
  static const Color bright = Color(0xFFFFFDF9);

  static const Color containerLowest = Color(0xFFFFFDF9);

  static const Color containerLow = Color(0xFFF3EEE4);

  static const Color container = Color(0xFFEFE9DD);

  static const Color containerHigh = Color(0xFFECE5D8);

  static const Color containerHighest = Color(0xFFEBE5D8);

  static const Color dim = Color(0xFFE7E1D4);
}

abstract final class SynapseSurfaceRampDark {
  static const Color bright = Color(0xFF2B2A25);

  static const Color containerLowest = Color(0xFF0E0E0C);

  static const Color containerLow = Color(0xFF1B1A17);

  static const Color container = Color(0xFF1E1D19);

  static const Color containerHigh = Color(0xFF21201C);

  static const Color containerHighest = Color(0xFF23221E);

  static const Color dim = Color(0xFF0C0C0A);
}

abstract final class SynapseSchemes {
  static final ColorScheme light = ColorScheme.fromSeed(seedColor: synapseSeed)
      .copyWith(
        primary: SynapsePaletteLight.primary,
        onPrimary: SynapsePaletteLight.onPrimary,
        primaryContainer: SynapsePaletteLight.primaryContainer,
        onPrimaryContainer: SynapsePaletteLight.onPrimaryContainer,
        inversePrimary: SynapsePaletteDark.primary,
        surface: SynapsePaletteLight.canvas,
        onSurface: SynapsePaletteLight.ink,
        onSurfaceVariant: SynapsePaletteLight.muted,
        surfaceDim: SynapseSurfaceRampLight.dim,
        surfaceBright: SynapseSurfaceRampLight.bright,
        surfaceContainerLowest: SynapseSurfaceRampLight.containerLowest,
        surfaceContainerLow: SynapseSurfaceRampLight.containerLow,
        surfaceContainer: SynapseSurfaceRampLight.container,
        surfaceContainerHigh: SynapseSurfaceRampLight.containerHigh,
        surfaceContainerHighest: SynapseSurfaceRampLight.containerHighest,
        outline: SynapsePaletteLight.border,
        outlineVariant: SynapsePaletteLight.hairline,
        error: SynapsePaletteLight.error,
        onError: SynapsePaletteLight.onError,
        errorContainer: SynapsePaletteLight.errorContainer,
        onErrorContainer: SynapsePaletteLight.onErrorContainer,
        inverseSurface: SynapsePaletteLight.inverseSurface,
        onInverseSurface: SynapsePaletteLight.onInverseSurface,
        scrim: const Color(0xFF000000),

        surfaceTint: SynapsePaletteLight.canvas,
      );

  static final ColorScheme dark =
      ColorScheme.fromSeed(
        seedColor: synapseSeed,
        brightness: Brightness.dark,
      ).copyWith(
        primary: SynapsePaletteDark.primary,
        onPrimary: SynapsePaletteDark.onPrimary,
        primaryContainer: SynapsePaletteDark.primaryContainer,
        onPrimaryContainer: SynapsePaletteDark.onPrimaryContainer,
        inversePrimary: SynapsePaletteLight.primary,
        surface: SynapsePaletteDark.canvas,
        onSurface: SynapsePaletteDark.ink,
        onSurfaceVariant: SynapsePaletteDark.muted,
        surfaceDim: SynapseSurfaceRampDark.dim,
        surfaceBright: SynapseSurfaceRampDark.bright,
        surfaceContainerLowest: SynapseSurfaceRampDark.containerLowest,
        surfaceContainerLow: SynapseSurfaceRampDark.containerLow,
        surfaceContainer: SynapseSurfaceRampDark.container,
        surfaceContainerHigh: SynapseSurfaceRampDark.containerHigh,
        surfaceContainerHighest: SynapseSurfaceRampDark.containerHighest,
        outline: SynapsePaletteDark.border,
        outlineVariant: SynapsePaletteDark.hairline,
        error: SynapsePaletteDark.error,
        onError: SynapsePaletteDark.onError,
        errorContainer: SynapsePaletteDark.errorContainer,
        onErrorContainer: SynapsePaletteDark.onErrorContainer,
        inverseSurface: SynapsePaletteDark.inverseSurface,
        onInverseSurface: SynapsePaletteDark.onInverseSurface,
        scrim: const Color(0xFF000000),
        surfaceTint: SynapsePaletteDark.canvas,
      );
}
