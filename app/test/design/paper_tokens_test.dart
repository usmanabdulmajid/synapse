library;

import 'dart:ui' show Color, Size;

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
        'backLift': 0.06,
        'creaseOpacity': 0.16,
        'creaseWidth': 1,
        'creaseShadowOpacity': 0.07,
        'creaseShadowWidth': 3,
      };

      final actual = <String, double>{
        'restingFoldRatio': SynapsePaper.restingFoldRatio,
        'backLift': SynapsePaper.backLift,
        'creaseOpacity': SynapsePaper.creaseOpacity,
        'creaseWidth': SynapsePaper.creaseWidth,
        'creaseShadowOpacity': SynapsePaper.creaseShadowOpacity,
        'creaseShadowWidth': SynapsePaper.creaseShadowWidth,
      };

      expect(actual, expected);
    });

    test('the resting corner scales with the card, and fits it', () {
      expect(SynapsePaper.restingFold(140), closeTo(21, 1e-9));
      expect(SynapsePaper.restingFold(120), closeTo(18, 1e-9));
      expect(SynapsePaper.restingFold(210), closeTo(31.5, 1e-9));

      const leg120 = 18 * 1.4142135623730951;
      expect(
        SynapsePaper.restingLeg(const Size(360, 120)),
        closeTo(leg120, 1e-9),
      );
      final travel = SynapsePaper.restingTravel(const Size(360, 120));
      expect(travel.dx, closeTo(-leg120, 1e-9));
      expect(travel.dy, closeTo(leg120, 1e-9));
      final corner = SynapsePaper.restingCorner(const Size(360, 120));
      expect(corner.dx, closeTo(360 - leg120, 1e-9));
      expect(corner.dy, closeTo(leg120, 1e-9));

      final narrowLeg = SynapsePaper.restingLeg(const Size(20, 210));
      expect(narrowLeg, lessThanOrEqualTo(20));
      expect(
        SynapsePaper.restingCorner(const Size(20, 210)).dx,
        inInclusiveRange(0, 20),
      );
      expect(
        SynapsePaper.restingCorner(const Size(20, 210)).dy,
        inInclusiveRange(0, 210),
      );

      for (final height in [48.0, 120.0, 210.0, 400.0]) {
        for (final width in [60.0, 200.0, 400.0]) {
          final corner = SynapsePaper.restingCorner(Size(width, height));
          expect(corner.dx, inInclusiveRange(0, width));
          expect(corner.dy, inInclusiveRange(0, height));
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
