library;

import 'package:flutter/material.dart';

import 'seed.dart';

typedef ColorResolver = Color Function(ColorScheme scheme);

Color _surface(ColorScheme scheme) => scheme.surface;
Color _onSurface(ColorScheme scheme) => scheme.onSurface;
Color _surfaceContainerLow(ColorScheme scheme) => scheme.surfaceContainerLow;
Color _surfaceContainerHighest(ColorScheme scheme) =>
    scheme.surfaceContainerHighest;
Color _onSurfaceVariant(ColorScheme scheme) => scheme.onSurfaceVariant;
Color _outlineVariant(ColorScheme scheme) => scheme.outlineVariant;
Color _outline(ColorScheme scheme) => scheme.outline;
Color _primary(ColorScheme scheme) => scheme.primary;
Color _onPrimary(ColorScheme scheme) => scheme.onPrimary;
Color _primaryContainer(ColorScheme scheme) => scheme.primaryContainer;
Color _onPrimaryContainer(ColorScheme scheme) => scheme.onPrimaryContainer;
Color _error(ColorScheme scheme) => scheme.error;
Color _onError(ColorScheme scheme) => scheme.onError;
Color _errorContainer(ColorScheme scheme) => scheme.errorContainer;
Color _onErrorContainer(ColorScheme scheme) => scheme.onErrorContainer;
Color _inverseSurface(ColorScheme scheme) => scheme.inverseSurface;
Color _onInverseSurface(ColorScheme scheme) => scheme.onInverseSurface;
Color _scrim(ColorScheme scheme) => scheme.scrim;

enum ColorRole {
  canvas('canvas', light: _surface, dark: _surface),

  onCanvas('onCanvas', light: _onSurface, dark: _onSurface),

  surface('surface', light: _surfaceContainerLow, dark: _surfaceContainerLow),

  surfaceSoft(
    'surfaceSoft',
    light: _surfaceContainerHighest,
    dark: _surfaceContainerHighest,
  ),

  onSurface('onSurface', light: _onSurface, dark: _onSurface),

  onSurfaceVariant(
    'onSurfaceVariant',
    light: _onSurfaceVariant,
    dark: _onSurfaceVariant,
  ),

  outlineHairline(
    'outlineHairline',
    light: _outlineVariant,
    dark: _outlineVariant,
  ),

  borderInteractive('borderInteractive', light: _outline, dark: _outline),

  primary('primary', light: _primary, dark: _primary),

  onPrimary('onPrimary', light: _onPrimary, dark: _onPrimary),

  primaryContainer(
    'primaryContainer',
    light: _primaryContainer,
    dark: _primaryContainer,
  ),

  onPrimaryContainer(
    'onPrimaryContainer',
    light: _onPrimaryContainer,
    dark: _onPrimaryContainer,
  ),

  error('error', light: _error, dark: _error),

  onError('onError', light: _onError, dark: _onError),

  errorContainer(
    'errorContainer',
    light: _errorContainer,
    dark: _errorContainer,
  ),

  onErrorContainer(
    'onErrorContainer',
    light: _onErrorContainer,
    dark: _onErrorContainer,
  ),

  inverseSurface(
    'inverseSurface',
    light: _inverseSurface,
    dark: _inverseSurface,
  ),

  onInverseSurface(
    'onInverseSurface',
    light: _onInverseSurface,
    dark: _onInverseSurface,
  ),

  focusRing('focusRing', light: _primary, dark: _primary),

  scrim('scrim', light: _scrim, dark: _scrim);

  const ColorRole(this.name, {required this.light, required this.dark});

  final String name;

  final ColorResolver light;

  final ColorResolver dark;

  Color resolve(ColorScheme scheme) =>
      scheme.brightness == Brightness.light ? light(scheme) : dark(scheme);
}

@immutable
final class SynapseColors extends ThemeExtension<SynapseColors> {
  const SynapseColors._({
    required this.canvas,
    required this.onCanvas,
    required this.surface,
    required this.surfaceSoft,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outlineHairline,
    required this.borderInteractive,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.inverseSurface,
    required this.onInverseSurface,
    required this.focusRing,
    required this.scrim,
  });

  factory SynapseColors.light() =>
      SynapseColors.of(ColorScheme.fromSeed(seedColor: synapseSeed));

  factory SynapseColors.dark() => SynapseColors.of(
    ColorScheme.fromSeed(seedColor: synapseSeed, brightness: Brightness.dark),
  );

  factory SynapseColors.of(ColorScheme scheme) => SynapseColors._(
    canvas: ColorRole.canvas.resolve(scheme),
    onCanvas: ColorRole.onCanvas.resolve(scheme),
    surface: ColorRole.surface.resolve(scheme),
    surfaceSoft: ColorRole.surfaceSoft.resolve(scheme),
    onSurface: ColorRole.onSurface.resolve(scheme),
    onSurfaceVariant: ColorRole.onSurfaceVariant.resolve(scheme),
    outlineHairline: ColorRole.outlineHairline.resolve(scheme),
    borderInteractive: ColorRole.borderInteractive.resolve(scheme),
    primary: ColorRole.primary.resolve(scheme),
    onPrimary: ColorRole.onPrimary.resolve(scheme),
    primaryContainer: ColorRole.primaryContainer.resolve(scheme),
    onPrimaryContainer: ColorRole.onPrimaryContainer.resolve(scheme),
    error: ColorRole.error.resolve(scheme),
    onError: ColorRole.onError.resolve(scheme),
    errorContainer: ColorRole.errorContainer.resolve(scheme),
    onErrorContainer: ColorRole.onErrorContainer.resolve(scheme),
    inverseSurface: ColorRole.inverseSurface.resolve(scheme),
    onInverseSurface: ColorRole.onInverseSurface.resolve(scheme),
    focusRing: ColorRole.focusRing.resolve(scheme),
    scrim: ColorRole.scrim.resolve(scheme),
  );

  final Color canvas;

  final Color onCanvas;

  final Color surface;

  final Color surfaceSoft;

  final Color onSurface;

  final Color onSurfaceVariant;

  final Color outlineHairline;

  final Color borderInteractive;

  final Color primary;

  final Color onPrimary;

  final Color primaryContainer;

  final Color onPrimaryContainer;

  final Color error;

  final Color onError;

  final Color errorContainer;

  final Color onErrorContainer;

  final Color inverseSurface;

  final Color onInverseSurface;

  final Color focusRing;

  final Color scrim;

  Color resolve(ColorRole role) => switch (role) {
    ColorRole.canvas => canvas,
    ColorRole.onCanvas => onCanvas,
    ColorRole.surface => surface,
    ColorRole.surfaceSoft => surfaceSoft,
    ColorRole.onSurface => onSurface,
    ColorRole.onSurfaceVariant => onSurfaceVariant,
    ColorRole.outlineHairline => outlineHairline,
    ColorRole.borderInteractive => borderInteractive,
    ColorRole.primary => primary,
    ColorRole.onPrimary => onPrimary,
    ColorRole.primaryContainer => primaryContainer,
    ColorRole.onPrimaryContainer => onPrimaryContainer,
    ColorRole.error => error,
    ColorRole.onError => onError,
    ColorRole.errorContainer => errorContainer,
    ColorRole.onErrorContainer => onErrorContainer,
    ColorRole.inverseSurface => inverseSurface,
    ColorRole.onInverseSurface => onInverseSurface,
    ColorRole.focusRing => focusRing,
    ColorRole.scrim => scrim,
  };

  @override
  SynapseColors copyWith({
    Color? canvas,
    Color? onCanvas,
    Color? surface,
    Color? surfaceSoft,
    Color? onSurface,
    Color? onSurfaceVariant,
    Color? outlineHairline,
    Color? borderInteractive,
    Color? primary,
    Color? onPrimary,
    Color? primaryContainer,
    Color? onPrimaryContainer,
    Color? error,
    Color? onError,
    Color? errorContainer,
    Color? onErrorContainer,
    Color? inverseSurface,
    Color? onInverseSurface,
    Color? focusRing,
    Color? scrim,
  }) => SynapseColors._(
    canvas: canvas ?? this.canvas,
    onCanvas: onCanvas ?? this.onCanvas,
    surface: surface ?? this.surface,
    surfaceSoft: surfaceSoft ?? this.surfaceSoft,
    onSurface: onSurface ?? this.onSurface,
    onSurfaceVariant: onSurfaceVariant ?? this.onSurfaceVariant,
    outlineHairline: outlineHairline ?? this.outlineHairline,
    borderInteractive: borderInteractive ?? this.borderInteractive,
    primary: primary ?? this.primary,
    onPrimary: onPrimary ?? this.onPrimary,
    primaryContainer: primaryContainer ?? this.primaryContainer,
    onPrimaryContainer: onPrimaryContainer ?? this.onPrimaryContainer,
    error: error ?? this.error,
    onError: onError ?? this.onError,
    errorContainer: errorContainer ?? this.errorContainer,
    onErrorContainer: onErrorContainer ?? this.onErrorContainer,
    inverseSurface: inverseSurface ?? this.inverseSurface,
    onInverseSurface: onInverseSurface ?? this.onInverseSurface,
    focusRing: focusRing ?? this.focusRing,
    scrim: scrim ?? this.scrim,
  );

  @override
  SynapseColors lerp(SynapseColors? other, double t) {
    if (other == null) return this;
    return SynapseColors._(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      onCanvas: Color.lerp(onCanvas, other.onCanvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSoft: Color.lerp(surfaceSoft, other.surfaceSoft, t)!,
      onSurface: Color.lerp(onSurface, other.onSurface, t)!,
      onSurfaceVariant: Color.lerp(
        onSurfaceVariant,
        other.onSurfaceVariant,
        t,
      )!,
      outlineHairline: Color.lerp(outlineHairline, other.outlineHairline, t)!,
      borderInteractive: Color.lerp(
        borderInteractive,
        other.borderInteractive,
        t,
      )!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primaryContainer: Color.lerp(
        primaryContainer,
        other.primaryContainer,
        t,
      )!,
      onPrimaryContainer: Color.lerp(
        onPrimaryContainer,
        other.onPrimaryContainer,
        t,
      )!,
      error: Color.lerp(error, other.error, t)!,
      onError: Color.lerp(onError, other.onError, t)!,
      errorContainer: Color.lerp(errorContainer, other.errorContainer, t)!,
      onErrorContainer: Color.lerp(
        onErrorContainer,
        other.onErrorContainer,
        t,
      )!,
      inverseSurface: Color.lerp(inverseSurface, other.inverseSurface, t)!,
      onInverseSurface: Color.lerp(
        onInverseSurface,
        other.onInverseSurface,
        t,
      )!,
      focusRing: Color.lerp(focusRing, other.focusRing, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SynapseColors &&
      other.canvas == canvas &&
      other.onCanvas == onCanvas &&
      other.surface == surface &&
      other.surfaceSoft == surfaceSoft &&
      other.onSurface == onSurface &&
      other.onSurfaceVariant == onSurfaceVariant &&
      other.outlineHairline == outlineHairline &&
      other.borderInteractive == borderInteractive &&
      other.primary == primary &&
      other.onPrimary == onPrimary &&
      other.primaryContainer == primaryContainer &&
      other.onPrimaryContainer == onPrimaryContainer &&
      other.error == error &&
      other.onError == onError &&
      other.errorContainer == errorContainer &&
      other.onErrorContainer == onErrorContainer &&
      other.inverseSurface == inverseSurface &&
      other.onInverseSurface == onInverseSurface &&
      other.focusRing == focusRing &&
      other.scrim == scrim;

  @override
  int get hashCode => Object.hashAll([
    canvas,
    onCanvas,
    surface,
    surfaceSoft,
    onSurface,
    onSurfaceVariant,
    outlineHairline,
    borderInteractive,
    primary,
    onPrimary,
    primaryContainer,
    onPrimaryContainer,
    error,
    onError,
    errorContainer,
    onErrorContainer,
    inverseSurface,
    onInverseSurface,
    focusRing,
    scrim,
  ]);
}

extension SynapseColorTokens on BuildContext {
  SynapseColors get synapseColors {
    final theme = Theme.of(this);
    return theme.extension<SynapseColors>() ??
        SynapseColors.of(theme.colorScheme);
  }
}
