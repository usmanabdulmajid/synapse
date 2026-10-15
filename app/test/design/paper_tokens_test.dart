library;

import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

Color composite(Color over, Color backdrop) {
  final amount = over.a;
  return Color.from(
    alpha: 1,
    red: over.r * amount + backdrop.r * (1 - amount),
    green: over.g * amount + backdrop.g * (1 - amount),
    blue: over.b * amount + backdrop.b * (1 - amount),
  );
}

void main() {
  group('the paper tokens', () {
    test('the inventory is exactly the published paper values', () {
      const expected = <String, double>{
        'restingFoldRatio': 0.15,
        'foldTravelRatio': 0.45,
        'backLift': 0.06,
        'creaseOpacity': 0.16,
        'creaseWidth': 1,
        'creaseShadowOpacity': 0.07,
        'creaseShadowWidth': 3,
      };

      final actual = <String, double>{
        'restingFoldRatio': SynapsePaper.restingFoldRatio,
        'foldTravelRatio': SynapsePaper.foldTravelRatio,
        'backLift': SynapsePaper.backLift,
        'creaseOpacity': SynapsePaper.creaseOpacity,
        'creaseWidth': SynapsePaper.creaseWidth,
        'creaseShadowOpacity': SynapsePaper.creaseShadowOpacity,
        'creaseShadowWidth': SynapsePaper.creaseShadowWidth,
      };

      expect(actual, expected);
    });

    test('the span is the diagonal travel the foldTravelRatio names', () {
      expect(SynapsePaper.foldTravelSpan(360), closeTo(229.1026, 1e-4));
      expect(
        SynapsePaper.foldTravelSpan(360),
        closeTo(1.4142135623730951 * 162, 1e-9),
      );
      expect(SynapsePaper.foldTravelSpan(0), 0);
    });

    test('the resting fold scales with the card, and the cap with the card', () {
      expect(SynapsePaper.restingFold(140), closeTo(21, 1e-9));
      expect(SynapsePaper.restingFold(120), closeTo(18, 1e-9));
      expect(SynapsePaper.restingFold(210), closeTo(31.5, 1e-9));

      expect(SynapsePaper.maxFold(360, 120), closeTo(84.8528, 1e-4));
      expect(
        SynapsePaper.maxFold(360, 120),
        closeTo(120 / 1.4142135623730951, 1e-9),
      );

      expect(SynapsePaper.maxFold(80, 120), closeTo(40, 1e-9));

      const sheetHeight = SynapsePaper.cardHeight;
      final cap = SynapsePaper.maxFold(360, sheetHeight);
      expect(cap, closeTo(sheetHeight / 1.4142135623730951, 1e-9));
      expect(cap * 1.4142135623730951, closeTo(sheetHeight, 1e-9));

      final oldCap = sheetHeight / 1.4142135623730951 * 0.9;
      expect(oldCap, closeTo(133.6432, 1e-4));
      expect(cap, greaterThan(oldCap));
      expect(cap - oldCap, closeTo(14.8492, 1e-4));

      for (final height in [48.0, 120.0, 210.0, 400.0]) {
        for (final width in [60.0, 200.0, 400.0]) {
          expect(
            SynapsePaper.maxFold(width, height),
            lessThanOrEqualTo(height / 1.4142135623730951),
            reason:
                'a fold could reach past the far edge of a $width x $height card',
          );
          expect(
            SynapsePaper.maxFold(width, height),
            lessThanOrEqualTo(width / 2),
          );
          expect(SynapsePaper.restingFold(height), greaterThan(0));

          if (width >= SynapsePaper.restingFold(height) * 2) {
            expect(
              SynapsePaper.restingFold(height),
              lessThanOrEqualTo(SynapsePaper.maxFold(width, height)),
              reason: 'the resting corner is above the cap on $width x $height',
            );
          }
        }
      }
    });

    test('the back of the sheet is away from the surface, in both modes', () {
      for (final colors in [SynapseColors.light(), SynapseColors.dark()]) {
        final paper = colors.surface;
        final back = SynapsePaper.back(paper, colors);

        final expected = composite(
          colors.onSurface.withValues(alpha: SynapsePaper.backLift),
          paper,
        );
        expect(back, expected, reason: 'the back is not the declared blend');
        expect(back.a, 1, reason: 'the back must be opaque to be drawn on');

        final paperIsLighterThanInk =
            paper.computeLuminance() > colors.onSurface.computeLuminance();
        final delta = back.computeLuminance() - paper.computeLuminance();
        if (paperIsLighterThanInk) {
          expect(delta, lessThan(0), reason: 'light paper lit its own back');
        } else {
          expect(delta, greaterThan(0), reason: 'dark paper darkened its back');
        }

        for (final channel in [
          (back.r - paper.r, colors.onSurface.r - paper.r),
          (back.g - paper.g, colors.onSurface.g - paper.g),
          (back.b - paper.b, colors.onSurface.b - paper.b),
        ]) {
          expect(
            (channel.$1 - SynapsePaper.backLift * channel.$2).abs(),
            lessThan(1e-6),
            reason: 'a channel is not lifted by exactly backLift',
          );
        }
        expect(SynapsePaper.backLift, lessThan(0.25));
      }
    });

    test('the crease is quieter than the back, and opaque', () {
      for (final colors in [SynapseColors.light(), SynapseColors.dark()]) {
        final paper = colors.surface;
        final crease = SynapsePaper.crease(paper, colors);
        final shadow = SynapsePaper.creaseShadow(paper, colors);

        expect(crease.a, 1);
        expect(shadow.a, 1);
        expect(
          crease,
          composite(
            colors.onSurface.withValues(alpha: SynapsePaper.creaseOpacity),
            paper,
          ),
        );
        expect(
          shadow,
          composite(
            colors.onSurface.withValues(
              alpha: SynapsePaper.creaseShadowOpacity,
            ),
            SynapsePaper.back(paper, colors),
          ),
        );

        expect(
          (shadow.computeLuminance() - paper.computeLuminance()).abs(),
          lessThan(
            (crease.computeLuminance() - paper.computeLuminance()).abs(),
          ),
        );
      }
    });
  });
}
