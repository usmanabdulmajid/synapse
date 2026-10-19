library;

import 'dart:math' as math;

import 'package:flutter/material.dart' show Brightness, Color, ColorScheme;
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

double _worstOnBlurredBackdrop(ColorScheme scheme, Color foreground) {
  final fill = SynapseGlass.fill(scheme);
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

void main() {
  group('the glass tokens', () {
    test('the inventory is exactly the published glass values', () {
      const expected = <String, double>{
        'blurRadius': 24,
        'fillOpacityLight': 0.42,
        'fillOpacityDark': 0.45,
        'tintOpacityLight': 0.03,
        'tintOpacityDark': 0.08,
        'borderOpacityLight': 0.32,
        'borderOpacityDark': 0.2,
        'highlightOpacityLight': 0.55,
        'highlightOpacityDark': 0.32,
        'shadowOpacityLight': 0.08,
        'shadowOpacityDark': 0.28,
        'shadowBlur': 16,
        'shadowOffsetY': 3,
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
        'blurRadius': SynapseGlass.blurRadius,
        'fillOpacityLight': SynapseGlass.fillOpacityLight,
        'fillOpacityDark': SynapseGlass.fillOpacityDark,
        'tintOpacityLight': SynapseGlass.tintOpacityLight,
        'tintOpacityDark': SynapseGlass.tintOpacityDark,
        'borderOpacityLight': SynapseGlass.borderOpacityLight,
        'borderOpacityDark': SynapseGlass.borderOpacityDark,
        'highlightOpacityLight': SynapseGlass.highlightOpacityLight,
        'highlightOpacityDark': SynapseGlass.highlightOpacityDark,
        'shadowOpacityLight': SynapseGlass.shadowOpacityLight,
        'shadowOpacityDark': SynapseGlass.shadowOpacityDark,
        'shadowBlur': SynapseGlass.shadowBlur,
        'shadowOffsetY': SynapseGlass.shadowOffsetY,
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
      expect(SynapseGlass.blurRadius, greaterThan(0));
      for (final opacity in [
        SynapseGlass.fillOpacityLight,
        SynapseGlass.fillOpacityDark,
        SynapseGlass.borderOpacityLight,
        SynapseGlass.borderOpacityDark,
        SynapseGlass.highlightOpacityLight,
        SynapseGlass.highlightOpacityDark,
        SynapseGlass.shadowOpacityLight,
        SynapseGlass.shadowOpacityDark,
      ]) {
        expect(opacity, greaterThan(0));
        expect(opacity, lessThanOrEqualTo(1));
      }

      for (final opacity in [
        SynapseGlass.fillOpacityLight,
        SynapseGlass.fillOpacityDark,
      ]) {
        expect(
          opacity,
          inInclusiveRange(0.25, 0.45),
          reason:
              'the fill is not in the translucent range the reference shows; '
              'legibility is the blur\'s job, not the fill\'s',
        );
      }

      expect(
        SynapseGlass.blurRadius,
        inInclusiveRange(18, 32),
        reason:
            'the sigma is outside the range the reference shows: either the '
            'page behind the pane is gone, or its text still competes with the '
            'bar',
      );

      expect(SynapseGlass.shadowBlur, greaterThan(0));
      expect(SynapseGlass.shadowOffsetY, greaterThan(0));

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

      final fill = SynapseGlass.fill(SynapseTheme.lightScheme).color;
      expect(fill.a, lessThan(1), reason: 'the fill is not translucent');
      expect(
        fill.a,
        SynapseGlass.fillOpacityLight,
        reason: 'the fill alpha is not the declared step',
      );
    });

    test('the tint moves the fill towards the palette accent', () {
      for (final scheme in [
        SynapseTheme.lightScheme,
        SynapseTheme.darkScheme,
      ]) {
        final colors = SynapseColors.of(scheme);
        final tinted = SynapseGlass.fill(scheme).over(colors.canvas);
        final plain = GlassFill(
          colors.surface.withValues(alpha: SynapseGlass.fillOpacityLight),
        ).over(colors.canvas);

        expect(
          tinted,
          isNot(plain),
          reason: '${scheme.brightness.name}: the fill carries no tint',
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
                '${scheme.brightness.name}: the tint pushed the $name channel '
                'past the accent rather than towards it',
          );
        }
      }
    });

    test('the two modes are actually different glass', () {
      final light = SynapseGlass.fill(SynapseTheme.lightScheme);
      final dark = SynapseGlass.fill(SynapseTheme.darkScheme);
      expect(light.color, isNot(dark.color));
      expect(light.color.a, isNot(dark.color.a));
      expect(light.color.a, lessThan(1));
      expect(dark.color.a, lessThan(1));

      expect(dark.color.a, greaterThan(light.color.a));
    });

    test('the label clears the body floor over the worst blurred backdrop', () {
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

        for (final (name, foreground) in [
          ('selected', colors.primary),
          ('unselected', colors.onSurfaceVariant),
        ]) {
          final worst = _worstOnBlurredBackdrop(scheme, foreground);
          final onDarkest = _ratioAtLuminance(
            foreground,
            SynapseGlass.fill(scheme),
            bounds.darkest,
          );
          final onLightest = _ratioAtLuminance(
            foreground,
            SynapseGlass.fill(scheme),
            bounds.lightest,
          );
          final onOwnSurfaces = _backdropSurfaces(scheme)
              .map(
                (s) => contrastRatio(
                  foreground,
                  SynapseGlass.fill(scheme).over(s),
                ),
              )
              .reduce(math.min);
          // ignore: avoid_print
          print(
            '$mode ${name.padRight(10)} '
            'worst ${worst.toStringAsFixed(2)}:1 '
            "(over the scheme's own surfaces "
            '${onOwnSurfaces.toStringAsFixed(2)}:1, '
            'over the lightest grey ${onLightest.toStringAsFixed(2)}:1, '
            'over the darkest grey ${onDarkest.toStringAsFixed(2)}:1)',
          );
          expect(
            worst,
            greaterThanOrEqualTo(ContrastFloor.body.minimum),
            reason:
                '$mode: the $name bar label on the glass is '
                '${worst.toStringAsFixed(2)}:1 over the worst blurred '
                'backdrop, below the 4.5:1 body floor',
          );
        }
      }
    });

    test(
      'the fill is translucent enough for the backdrop to be the variable',
      () {
        for (final scheme in [
          SynapseTheme.lightScheme,
          SynapseTheme.darkScheme,
        ]) {
          final fill = SynapseGlass.fill(scheme);
          expect(fill.color.a, lessThan(1));
          final bounds = _backdropBounds(scheme);
          expect(
            fill.over(_greyOfLuminance(bounds.lightest)),
            isNot(fill.over(_greyOfLuminance(bounds.darkest))),
            reason:
                '${scheme.brightness.name}: the fill is opaque enough that the '
                'backdrop makes no difference, so it is not a lens',
          );
        }
      },
    );

    test('the rim is specular light, not a drawn outline', () {
      for (final scheme in [
        SynapseTheme.lightScheme,
        SynapseTheme.darkScheme,
      ]) {
        final mode = scheme.brightness.name;
        final rim = SynapseGlass.border(scheme);
        final highlight = SynapseGlass.highlight(scheme);
        expect(
          (rim.r, rim.g, rim.b),
          (1.0, 1.0, 1.0),
          reason: '$mode: the rim is not the white of a lit edge',
        );
        expect(
          (highlight.r, highlight.g, highlight.b),
          (1.0, 1.0, 1.0),
          reason: '$mode: the top highlight is not white',
        );
        expect(
          rim.a,
          scheme.brightness == Brightness.dark
              ? SynapseGlass.borderOpacityDark
              : SynapseGlass.borderOpacityLight,
        );
        final composited = SynapseGlass.fill(scheme)
            .over(SynapseColors.of(scheme).canvas);
        final lit = GlassFill(rim).over(composited);
        expect(
          lit.computeLuminance(),
          greaterThanOrEqualTo(composited.computeLuminance()),
          reason: '$mode: the rim darkens the edge instead of lighting it',
        );

        expect(highlight.a, greaterThan(rim.a));
      }
    });

    test('the shadow is black, soft and short', () {
      for (final scheme in [
        SynapseTheme.lightScheme,
        SynapseTheme.darkScheme,
      ]) {
        final mode = scheme.brightness.name;
        final shadow = SynapseGlass.shadow(scheme);
        expect(
          (shadow.r, shadow.g, shadow.b),
          (0.0, 0.0, 0.0),
          reason: '$mode: the shadow is not black',
        );
        expect(shadow.a, greaterThan(0));
        expect(
          shadow.a,
          lessThanOrEqualTo(0.4),
          reason:
              '$mode: the shadow is heavy enough to lift the bar off the page',
        );
        expect(
          SynapseGlass.shadowBlur,
          greaterThan(SynapseGlass.shadowOffsetY),
        );
      }
    });
  });
}
