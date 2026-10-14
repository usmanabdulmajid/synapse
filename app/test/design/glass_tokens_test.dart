library;

import 'dart:math' as math;

import 'package:flutter/material.dart' show Color;
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

void main() {
  group('the glass tokens', () {
    test('the inventory is exactly the published glass values', () {
      const expected = <String, double>{
        'blurRadius': 24,
        'fillOpacityLight': 0.86,
        'fillOpacityDark': 0.84,
        'tintOpacityLight': 0.12,
        'tintOpacityDark': 0.16,
        'borderOpacityLight': 0.45,
        'borderOpacityDark': 0.35,
        'highlightOpacityLight': 0.35,
        'highlightOpacityDark': 0.22,
        'hairline': 1,
        'ringInset': 1,
        'itemHeight': 48,
        'itemMinWidth': 64,
        'addButton': 52,
        'barPadding': 8,
        'barHeight': 64,
        'barWidth': 480,
        'itemPadding': 12,
        'gap': 12,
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
      ]) {
        expect(opacity, greaterThan(0));
        expect(opacity, lessThanOrEqualTo(1));
      }

      expect(SynapseGlass.fillOpacityLight, greaterThanOrEqualTo(0.7));
      expect(SynapseGlass.fillOpacityDark, greaterThanOrEqualTo(0.7));
      expect(SynapseGlass.fillOpacityLight, lessThan(1));
      expect(SynapseGlass.fillOpacityDark, lessThan(1));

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

      expect(light.color.a, greaterThan(dark.color.a));
    });

    test('the label on the fill clears the body floor, over the canvas', () {
      for (final scheme in [
        SynapseTheme.lightScheme,
        SynapseTheme.darkScheme,
      ]) {
        final colors = SynapseColors.of(scheme);
        final composited = SynapseGlass.fill(scheme).over(colors.canvas);
        expect(composited.a, 1, reason: 'the fill was never composited');
        expect(
          contrastRatio(colors.onSurface, composited),
          greaterThanOrEqualTo(ContrastFloor.body.minimum),
          reason:
              '${scheme.brightness.name}: the bar label on the glass is below '
              'the 4.5:1 body floor',
        );

        expect(
          contrastRatio(colors.onSurfaceVariant, composited),
          greaterThanOrEqualTo(ContrastFloor.body.minimum),
          reason:
              '${scheme.brightness.name}: the unselected bar label on the glass '
              'is below the 4.5:1 body floor',
        );
      }
    });

    test('the border is perceivable against the fill it encloses', () {
      for (final scheme in [
        SynapseTheme.lightScheme,
        SynapseTheme.darkScheme,
      ]) {
        final colors = SynapseColors.of(scheme);
        final composited = SynapseGlass.fill(scheme).over(colors.canvas);
        final border = GlassFill(SynapseGlass.border(scheme)).over(composited);
        expect(
          contrastRatio(border, composited),
          greaterThanOrEqualTo(1.1),
          reason:
              '${scheme.brightness.name}: the glass hairline is invisible '
              'against its own fill',
        );
      }
    });
  });
}
