library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'color_tokens.dart';

enum ContrastFloor {
  body(4.5),

  largeText(3),

  boundary(3);

  const ContrastFloor(this.minimum);

  final double minimum;
}

@immutable
final class ContrastPairing {
  const ContrastPairing({
    required this.name,
    required this.foreground,
    required this.background,
    required this.floor,
  });

  final String name;

  final ColorRole foreground;

  final ColorRole background;

  final ContrastFloor floor;

  double ratioIn(ColorScheme scheme) =>
      contrastRatio(foreground.resolve(scheme), background.resolve(scheme));
}

double contrastRatio(Color a, Color b) {
  final first = a.computeLuminance();
  final second = b.computeLuminance();
  final lighter = math.max(first, second);
  final darker = math.min(first, second);
  return (lighter + 0.05) / (darker + 0.05);
}

abstract final class SynapseContrast {
  static const List<ContrastPairing> bodyText = [
    ContrastPairing(
      name: 'onCanvas on canvas',
      foreground: ColorRole.onCanvas,
      background: ColorRole.canvas,
      floor: ContrastFloor.body,
    ),
    ContrastPairing(
      name: 'onSurface on surface',
      foreground: ColorRole.onSurface,
      background: ColorRole.surface,
      floor: ContrastFloor.body,
    ),
    ContrastPairing(
      name: 'onSurface on surfaceSoft',
      foreground: ColorRole.onSurface,
      background: ColorRole.surfaceSoft,
      floor: ContrastFloor.body,
    ),
    ContrastPairing(
      name: 'onSurface on errorContainer',
      foreground: ColorRole.onSurface,
      background: ColorRole.errorContainer,
      floor: ContrastFloor.body,
    ),
    ContrastPairing(
      name: 'onSurfaceVariant on canvas',
      foreground: ColorRole.onSurfaceVariant,
      background: ColorRole.canvas,
      floor: ContrastFloor.body,
    ),
    ContrastPairing(
      name: 'onSurfaceVariant on surface',
      foreground: ColorRole.onSurfaceVariant,
      background: ColorRole.surface,
      floor: ContrastFloor.body,
    ),
    ContrastPairing(
      name: 'onSurfaceVariant on surfaceSoft',
      foreground: ColorRole.onSurfaceVariant,
      background: ColorRole.surfaceSoft,
      floor: ContrastFloor.body,
    ),
    ContrastPairing(
      name: 'onPrimary on primary',
      foreground: ColorRole.onPrimary,
      background: ColorRole.primary,
      floor: ContrastFloor.body,
    ),
    ContrastPairing(
      name: 'onPrimaryContainer on primaryContainer',
      foreground: ColorRole.onPrimaryContainer,
      background: ColorRole.primaryContainer,
      floor: ContrastFloor.body,
    ),
    ContrastPairing(
      name: 'onError on error',
      foreground: ColorRole.onError,
      background: ColorRole.error,
      floor: ContrastFloor.body,
    ),
    ContrastPairing(
      name: 'onErrorContainer on errorContainer',
      foreground: ColorRole.onErrorContainer,
      background: ColorRole.errorContainer,
      floor: ContrastFloor.body,
    ),
    ContrastPairing(
      name: 'onInverseSurface on inverseSurface',
      foreground: ColorRole.onInverseSurface,
      background: ColorRole.inverseSurface,
      floor: ContrastFloor.body,
    ),
    ContrastPairing(
      name: 'error on canvas',
      foreground: ColorRole.error,
      background: ColorRole.canvas,
      floor: ContrastFloor.body,
    ),
    ContrastPairing(
      name: 'error on surface',
      foreground: ColorRole.error,
      background: ColorRole.surface,
      floor: ContrastFloor.body,
    ),
  ];

  static const List<ContrastPairing> largeText = [
    ContrastPairing(
      name: 'primary on canvas',
      foreground: ColorRole.primary,
      background: ColorRole.canvas,
      floor: ContrastFloor.largeText,
    ),
    ContrastPairing(
      name: 'primary on surface',
      foreground: ColorRole.primary,
      background: ColorRole.surface,
      floor: ContrastFloor.largeText,
    ),
  ];

  static const List<ContrastPairing> boundaries = [
    ContrastPairing(
      name: 'borderInteractive on canvas',
      foreground: ColorRole.borderInteractive,
      background: ColorRole.canvas,
      floor: ContrastFloor.boundary,
    ),
    ContrastPairing(
      name: 'borderInteractive on surface',
      foreground: ColorRole.borderInteractive,
      background: ColorRole.surface,
      floor: ContrastFloor.boundary,
    ),
    ContrastPairing(
      name: 'borderInteractive on surfaceSoft',
      foreground: ColorRole.borderInteractive,
      background: ColorRole.surfaceSoft,
      floor: ContrastFloor.boundary,
    ),
    ContrastPairing(
      name: 'focusRing on canvas',
      foreground: ColorRole.focusRing,
      background: ColorRole.canvas,
      floor: ContrastFloor.boundary,
    ),
    ContrastPairing(
      name: 'focusRing on surface',
      foreground: ColorRole.focusRing,
      background: ColorRole.surface,
      floor: ContrastFloor.boundary,
    ),
  ];

  static const List<ContrastPairing> all = [
    ...bodyText,
    ...largeText,
    ...boundaries,
  ];
}
