library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

void main() {
  group('light roles', () {
    final colors = SynapseColors.light();

    test('paper and ink', () {
      expect(colors.canvas, const Color(0xFFFAF7F0));
      expect(colors.surface, const Color(0xFFF3EEE4));
      expect(colors.surfaceSoft, const Color(0xFFEBE5D8));
      expect(colors.onCanvas, const Color(0xFF1B1A15));
      expect(colors.onSurface, const Color(0xFF1B1A15));
      expect(colors.onSurfaceVariant, const Color(0xFF5C574A));
    });

    test('edges', () {
      expect(colors.outlineHairline, const Color(0xFFDED7C7));
      expect(colors.borderInteractive, const Color(0xFF847B69));
    });

    test('the one accent', () {
      expect(colors.primary, const Color(0xFF2F5D4E));
      expect(colors.onPrimary, const Color(0xFFFFFFFF));
      expect(colors.primaryContainer, const Color(0xFFDCE7E0));
      expect(colors.onPrimaryContainer, const Color(0xFF16302A));
      expect(colors.focusRing, const Color(0xFF2F5D4E));
    });

    test('failure', () {
      expect(colors.error, const Color(0xFF8C2F2A));
      expect(colors.onError, const Color(0xFFFFFFFF));
      expect(colors.errorContainer, const Color(0xFFF7DDD9));
      expect(colors.onErrorContainer, const Color(0xFF4A1512));
    });

    test('inverse and scrim', () {
      expect(colors.inverseSurface, const Color(0xFF1B1A15));
      expect(colors.onInverseSurface, const Color(0xFFFAF7F0));
      expect(colors.scrim, const Color(0xFF000000));
    });
  });

  group('dark roles', () {
    final colors = SynapseColors.dark();

    test('paper and ink', () {
      expect(colors.canvas, const Color(0xFF121210));
      expect(colors.surface, const Color(0xFF1B1A17));
      expect(colors.surfaceSoft, const Color(0xFF23221E));
      expect(colors.onCanvas, const Color(0xFFEAE6DC));
      expect(colors.onSurface, const Color(0xFFEAE6DC));
      expect(colors.onSurfaceVariant, const Color(0xFFA8A291));
    });

    test('edges', () {
      expect(colors.outlineHairline, const Color(0xFF33312B));
      expect(colors.borderInteractive, const Color(0xFF787160));
    });

    test('the one accent', () {
      expect(colors.primary, const Color(0xFF9CC6B3));
      expect(colors.onPrimary, const Color(0xFF10221C));
      expect(colors.primaryContainer, const Color(0xFF24443A));
      expect(colors.onPrimaryContainer, const Color(0xFFC6E3D5));
      expect(colors.focusRing, const Color(0xFF9CC6B3));
    });

    test('failure', () {
      expect(colors.error, const Color(0xFFF0A8A2));
      expect(colors.onError, const Color(0xFF2A0F0C));
      expect(colors.errorContainer, const Color(0xFF4A2320));
      expect(colors.onErrorContainer, const Color(0xFFF7D9D5));
    });

    test('inverse and scrim', () {
      expect(colors.inverseSurface, const Color(0xFFEAE6DC));
      expect(colors.onInverseSurface, const Color(0xFF1B1A15));
      expect(colors.scrim, const Color(0xFF000000));
    });
  });

  group('the neutral container ramp', () {
    test('light surfaces a dialog, sheet or menu could be painted on', () {
      final scheme = SynapseTheme.lightScheme;
      expect(scheme.surfaceContainerLowest, const Color(0xFFFFFDF9));
      expect(scheme.surfaceContainerLow, const Color(0xFFF3EEE4));
      expect(scheme.surfaceContainer, const Color(0xFFEFE9DD));
      expect(scheme.surfaceContainerHigh, const Color(0xFFECE5D8));
      expect(scheme.surfaceContainerHighest, const Color(0xFFEBE5D8));
      expect(scheme.surfaceDim, const Color(0xFFE7E1D4));
      expect(scheme.surfaceBright, const Color(0xFFFFFDF9));
    });

    test('dark surfaces a dialog, sheet or menu could be painted on', () {
      final scheme = SynapseTheme.darkScheme;
      expect(scheme.surfaceContainerLowest, const Color(0xFF0E0E0C));
      expect(scheme.surfaceContainerLow, const Color(0xFF1B1A17));
      expect(scheme.surfaceContainer, const Color(0xFF1E1D19));
      expect(scheme.surfaceContainerHigh, const Color(0xFF21201C));
      expect(scheme.surfaceContainerHighest, const Color(0xFF23221E));
      expect(scheme.surfaceDim, const Color(0xFF0C0C0A));
      expect(scheme.surfaceBright, const Color(0xFF2B2A25));
    });

    test('no Material tint is left to wash the app bar on scroll', () {
      expect(SynapseTheme.lightScheme.surfaceTint, const Color(0xFFFAF7F0));
      expect(SynapseTheme.darkScheme.surfaceTint, const Color(0xFF121210));
    });

    test('the accent is not the old seed', () {
      expect(SynapseTheme.lightScheme.primary, isNot(const Color(0xFF3A5BA0)));
      expect(
        SynapseTheme.lightScheme.primary,
        const Color(0xFF2F5D4E),
        reason: 'the owner asked for a substantial change from the blue seed',
      );
    });
  });

  group('the paper palette is untouched', () {
    test('all twelve tones are exactly the protected values', () {
      expect(SynapsePaperTone.neutral.paper, const Color(0xFFF4F1EA));
      expect(SynapsePaperTone.yellow.paper, const Color(0xFFE9EFA5));
      expect(SynapsePaperTone.pink.paper, const Color(0xFFF2C5D9));
      expect(SynapsePaperTone.lavender.paper, const Color(0xFFDCD0E8));
      expect(SynapsePaperTone.blue.paper, const Color(0xFFBDE5EA));
      expect(SynapsePaperTone.peach.paper, const Color(0xFFF5D0B9));
      expect(SynapsePaperTone.sage.paper, const Color(0xFFC9DDC4));
      expect(SynapsePaperTone.mint.paper, const Color(0xFFC5E5D8));
      expect(SynapsePaperTone.powder.paper, const Color(0xFFCDDDF3));
      expect(SynapsePaperTone.rose.paper, const Color(0xFFE7C2C0));
      expect(SynapsePaperTone.apricot.paper, const Color(0xFFF0DFB6));
      expect(SynapsePaperTone.slate.paper, const Color(0xFFD7DCE3));
    });
  });
}
