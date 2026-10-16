library;

import 'dart:math' as math;

import 'package:flutter/material.dart' show Color, ColorScheme;
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

List<Color> _backdropSurfaces(ColorScheme scheme) => [
  scheme.surface,
  scheme.surfaceContainerLowest,
  scheme.surfaceContainerLow,
  scheme.surfaceContainer,
  scheme.surfaceContainerHigh,
  scheme.surfaceContainerHighest,
  scheme.surfaceDim,
  scheme.surfaceBright,
];

({double darkest, double lightest}) _backdropBounds(ColorScheme scheme) {
  final luminances = _backdropSurfaces(scheme)
      .map((color) => color.computeLuminance())
      .toList();
  return (
    darkest: luminances.reduce(math.min),
    lightest: luminances.reduce(math.max),
  );
}

double _overNoteInk(ColorScheme scheme, GlassRole role, Color foreground) =>
    contrastRatio(
      foreground,
      SynapseGlass.fill(scheme, role).over(scheme.onSurfaceVariant),
    );

double _worstOnBackdrop(ColorScheme scheme, GlassRole role, Color foreground) {
  final fill = SynapseGlass.fill(scheme, role);
  final bounds = _backdropBounds(scheme);
  final readings = <double>[
    for (final surface in _backdropSurfaces(scheme))
      contrastRatio(foreground, fill.over(surface)),
    for (final luminance in [bounds.darkest, bounds.lightest])
      _ratioAtLuminance(foreground, fill, luminance),
  ];
  return readings.reduce(math.min);
}

double _ratioAtLuminance(
  Color foreground,
  GlassFill fill,
  double backdropLuminance,
) {
  final grey = _greyOfLuminance(backdropLuminance);
  return contrastRatio(foreground, fill.over(grey));
}

Color _greyOfLuminance(double luminance) {
  final clamped = luminance.clamp(0.0, 1.0);
  final channel = clamped <= 0.0031308
      ? clamped * 12.92
      : 1.055 * math.pow(clamped, 1 / 2.4) - 0.055;
  return Color.from(alpha: 1, red: channel, green: channel, blue: channel);
}

const _foregrounds = <(String, GlassRole, String)>[
  ('bar/selected', GlassRole.bar, 'primary'),
  ('bar/unselected', GlassRole.bar, 'onSurfaceVariant'),
  ('button/glyph', GlassRole.button, 'primary'),
];

Color _foregroundOf(SynapseColors colors, String name) => switch (name) {
  'primary' => colors.primary,
  'onSurfaceVariant' => colors.onSurfaceVariant,
  _ => throw ArgumentError('unknown foreground $name'),
};

void main() {
  group('the glass tokens', () {
    test('the inventory is exactly the published glass values', () {
      const expected = <String, double>{
        'blurRadius(bar)': 8,
        'blurRadius(button)': 8,
        'fillOpacityLight(bar)': 0.45,
        'fillOpacityLight(button)': 0.34,
        'fillOpacityDark(bar)': 0.4,
        'fillOpacityDark(button)': 0.38,
        'tintOpacityLight': 0.12,
        'tintOpacityDark': 0.16,
        'borderOpacityLight': 0.45,
        'borderOpacityDark': 0.35,
        'highlightOpacityLight': 0.35,
        'highlightOpacityDark': 0.22,
        'hairline': 1,
        'ringInset': 1,
        'itemHeight': 48,
        'itemMinWidth': 44,
        'addButton': 52,
        'barPadding': 8,
        'barHeight': 64,
        'barWidth': 360,
        'itemPadding': 12,
        'gap': 12,
        'iconLabelGap': 8,
        'icon': 24,
      };

      final actual = <String, double>{
        'blurRadius(bar)': SynapseGlass.blurRadius(GlassRole.bar),
        'blurRadius(button)': SynapseGlass.blurRadius(GlassRole.button),
        'fillOpacityLight(bar)': SynapseGlass.fillOpacityLight(GlassRole.bar),
        'fillOpacityLight(button)': SynapseGlass.fillOpacityLight(
          GlassRole.button,
        ),
        'fillOpacityDark(bar)': SynapseGlass.fillOpacityDark(GlassRole.bar),
        'fillOpacityDark(button)': SynapseGlass.fillOpacityDark(
          GlassRole.button,
        ),
        'tintOpacityLight': SynapseGlass.tintOpacityLight,
        'tintOpacityDark': SynapseGlass.tintOpacityDark,
        'borderOpacityLight': SynapseGlass.borderOpacityLight,
        'borderOpacityDark': SynapseGlass.borderOpacityDark,
        'highlightOpacityLight': SynapseGlass.highlightOpacityLight,
        'highlightOpacityDark': SynapseGlass.highlightOpacityDark,
        'hairline': SynapseGlass.hairline,
        'ringInset': SynapseGlass.ringInset,
        'itemHeight': SynapseGlass.itemHeight,
        'itemMinWidth': SynapseGlass.itemMinWidth,
        'addButton': SynapseGlass.addButton,
        'barPadding': SynapseGlass.barPadding,
        'barHeight': SynapseGlass.barHeight,
        'barWidth': SynapseGlass.barWidth,
        'itemPadding': SynapseGlass.itemPadding,
        'gap': SynapseGlass.gap,
        'iconLabelGap': SynapseGlass.iconLabelGap,
        'icon': SynapseGlass.icon,
      };

      expect(actual, expected);
    });

    test('an unselected item is filled with nothing, by token', () {
      expect(SynapseGlass.none, const Color(0x00000000));
      expect(SynapseGlass.none.a, 0);
    });

    test('every glass step is a usable value', () {
      for (final role in GlassRole.values) {
        expect(SynapseGlass.blurRadius(role), greaterThan(0));
        for (final opacity in [
          SynapseGlass.fillOpacityLight(role),
          SynapseGlass.fillOpacityDark(role),
        ]) {
          expect(opacity, greaterThan(0));
          expect(opacity, lessThanOrEqualTo(1));
        }
      }
      for (final opacity in [
        SynapseGlass.borderOpacityLight,
        SynapseGlass.borderOpacityDark,
        SynapseGlass.highlightOpacityLight,
        SynapseGlass.highlightOpacityDark,
      ]) {
        expect(opacity, greaterThan(0));
        expect(opacity, lessThanOrEqualTo(1));
      }

      for (final role in GlassRole.values) {
        for (final opacity in [
          SynapseGlass.fillOpacityLight(role),
          SynapseGlass.fillOpacityDark(role),
        ]) {
          expect(
            opacity,
            inInclusiveRange(0.3, 0.5),
            reason:
                'a ${role.name} fill outside the translucent band the '
                'reference shows',
          );
        }
      }

      for (final opacity in [
        (
          SynapseGlass.fillOpacityLight(GlassRole.button),
          SynapseGlass.fillOpacityLight(GlassRole.bar),
        ),
        (
          SynapseGlass.fillOpacityDark(GlassRole.button),
          SynapseGlass.fillOpacityDark(GlassRole.bar),
        ),
      ]) {
        expect(
          opacity.$1,
          lessThanOrEqualTo(opacity.$2),
          reason:
              'the button is the more opaque element; the roles are crossed',
        );
      }

      for (final role in GlassRole.values) {
        expect(
          SynapseGlass.blurRadius(role),
          inInclusiveRange(2, 16),
          reason:
              'a ${role.name} sigma outside the band the lens measurement '
              'supports: 40 washes the backdrop out, below 2 is not glass',
        );
      }

      expect(SynapseGlass.tintOpacityLight, lessThan(0.5));
      expect(SynapseGlass.tintOpacityDark, lessThan(0.5));
    });

    test('the fill is derived from the palette, not invented', () {
      final light = SynapseColors.light();
      final dark = SynapseColors.dark();

      expect(SynapseGlass.fillBase(SynapseTheme.lightScheme), light.surface);
      expect(SynapseGlass.fillBase(SynapseTheme.darkScheme), dark.surface);
      expect(
        SynapseGlass.fillTint(SynapseTheme.lightScheme),
        light.primary.withValues(alpha: SynapseGlass.tintOpacityLight),
      );
      expect(
        SynapseGlass.fillTint(SynapseTheme.darkScheme),
        dark.primary.withValues(alpha: SynapseGlass.tintOpacityDark),
      );

      for (final role in GlassRole.values) {
        final fill = SynapseGlass.fill(SynapseTheme.lightScheme, role).color;
        expect(fill.a, lessThan(1), reason: 'the ${role.name} fill is opaque');
        expect(
          fill.a,
          SynapseGlass.fillOpacityLight(role),
          reason: 'the ${role.name} fill alpha is not the declared step',
        );
      }
    });

    test('the two roles are actually tuned apart', () {
      for (final scheme in [
        SynapseTheme.lightScheme,
        SynapseTheme.darkScheme,
      ]) {
        final mode = scheme.brightness.name;
        expect(
          SynapseGlass.fillOpacityLight(GlassRole.bar),
          isNot(SynapseGlass.fillOpacityLight(GlassRole.button)),
          reason: '$mode: the bar and the button share one light fill',
        );
        expect(
          SynapseGlass.fillOpacityDark(GlassRole.bar),
          isNot(SynapseGlass.fillOpacityDark(GlassRole.button)),
          reason: '$mode: the bar and the button share one dark fill',
        );
        expect(
          SynapseGlass.fill(scheme, GlassRole.bar).color,
          isNot(SynapseGlass.fill(scheme, GlassRole.button).color),
        );
      }
    });

    test('the tint moves the fill towards the palette accent', () {
      for (final scheme in [
        SynapseTheme.lightScheme,
        SynapseTheme.darkScheme,
      ]) {
        final colors = SynapseColors.of(scheme);
        for (final role in GlassRole.values) {
          final tinted = SynapseGlass.fill(scheme, role).over(colors.canvas);
          final plain = GlassFill(
            colors.surface.withValues(
              alpha: SynapseGlass.fillOpacityLight(role),
            ),
          ).over(colors.canvas);

          expect(
            tinted,
            isNot(plain),
            reason: '${scheme.brightness.name}/${role.name}: no tint',
          );
          for (final channel in [
            (tinted.r, plain.r, colors.primary.r, 'red'),
            (tinted.g, plain.g, colors.primary.g, 'green'),
            (tinted.b, plain.b, colors.primary.b, 'blue'),
          ]) {
            final (tintedChannel, plainChannel, accentChannel, name) = channel;
            expect(
              tintedChannel,
              inInclusiveRange(
                math.min(plainChannel, accentChannel),
                math.max(plainChannel, accentChannel),
              ),
              reason:
                  '${scheme.brightness.name}/${role.name}: the tint pushed the '
                  '$name channel past the accent rather than towards it',
            );
          }
        }
      }
    });

    test('the two modes are actually different glass', () {
      for (final role in GlassRole.values) {
        final light = SynapseGlass.fill(SynapseTheme.lightScheme, role);
        final dark = SynapseGlass.fill(SynapseTheme.darkScheme, role);
        expect(light.color, isNot(dark.color));
        expect(light.color.a, isNot(dark.color.a));
        expect(light.color.a, lessThan(1));
        expect(dark.color.a, lessThan(1));
      }

      expect(
        SynapseGlass.fillOpacityLight(GlassRole.bar),
        greaterThan(SynapseGlass.fillOpacityDark(GlassRole.bar)),
      );
      expect(
        SynapseGlass.fillOpacityDark(GlassRole.button),
        greaterThan(SynapseGlass.fillOpacityLight(GlassRole.button)),
      );
    });

    test('every label clears the body floor over the surfaces behind it', () {
      for (final scheme in [
        SynapseTheme.lightScheme,
        SynapseTheme.darkScheme,
      ]) {
        final colors = SynapseColors.of(scheme);
        final bounds = _backdropBounds(scheme);
        final mode = scheme.brightness.name;

        // ignore: avoid_print
        print(
          '$mode backdrop bounds: '
          'darkest ${_greyOfLuminance(bounds.darkest)} '
          'lightest ${_greyOfLuminance(bounds.lightest)}',
        );

        for (final (name, role, foregroundName) in _foregrounds) {
          final foreground = _foregroundOf(colors, foregroundName);
          final worst = _worstOnBackdrop(scheme, role, foreground);
          final onOwnSurfaces = _backdropSurfaces(scheme)
              .map(
                (s) => contrastRatio(
                  foreground,
                  SynapseGlass.fill(scheme, role).over(s),
                ),
              )
              .reduce(math.min);
          final onNoteInk = _overNoteInk(scheme, role, foreground);
          // ignore: avoid_print
          print(
            '$mode ${name.padRight(16)} '
            'worst ${worst.toStringAsFixed(2)}:1 '
            "(over the scheme's own surfaces "
            '${onOwnSurfaces.toStringAsFixed(2)}:1, '
            'over a line of the note ink at the label '
            '${onNoteInk.toStringAsFixed(2)}:1)',
          );
          expect(
            worst,
            greaterThanOrEqualTo(ContrastFloor.body.minimum),
            reason:
                '$mode: $name on the glass is ${worst.toStringAsFixed(2)}:1 '
                'over the worst surface, below the '
                '${ContrastFloor.body.minimum}:1 body floor',
          );

          expect(
            onNoteInk,
            lessThan(ContrastFloor.body.minimum),
            reason:
                '$mode: $name now clears the body floor over the note ink '
                '(${onNoteInk.toStringAsFixed(2)}:1) — the withdrawal in this '
                "file's header is stale and can be replaced by the claim",
          );
        }
      }
    });

    test('the fill is translucent enough for the backdrop to be the '
        'variable', () {
      for (final scheme in [
        SynapseTheme.lightScheme,
        SynapseTheme.darkScheme,
      ]) {
        final bounds = _backdropBounds(scheme);
        for (final role in GlassRole.values) {
          final fill = SynapseGlass.fill(scheme, role);
          expect(fill.color.a, lessThan(1));
          expect(
            fill.over(_greyOfLuminance(bounds.lightest)),
            isNot(fill.over(_greyOfLuminance(bounds.darkest))),
            reason:
                '${scheme.brightness.name}/${role.name}: the fill is opaque '
                'enough that the backdrop makes no difference, so it is not a '
                'lens',
          );
        }
      }
    });

    test('the border is perceivable against the fill it encloses', () {
      for (final scheme in [
        SynapseTheme.lightScheme,
        SynapseTheme.darkScheme,
      ]) {
        final colors = SynapseColors.of(scheme);
        for (final role in GlassRole.values) {
          final composited = SynapseGlass.fill(
            scheme,
            role,
          ).over(colors.canvas);
          final border = GlassFill(SynapseGlass.border(scheme))
              .over(composited);
          expect(
            contrastRatio(border, composited),
            greaterThanOrEqualTo(1.1),
            reason:
                '${scheme.brightness.name}/${role.name}: the glass hairline is '
                'invisible against its own fill',
          );
        }
      }
    });
  });
}
