library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

void main() {
  group('the palette', () {
    test('is twelve tones, neutral first, with twelve distinct ids', () {
      expect(SynapsePaperPalette.tones, hasLength(12));
      expect(SynapsePaperPalette.tones.first, SynapsePaperTone.neutral);
      expect(SynapsePaperPalette.maximumTones, 12);
      expect(
        SynapsePaperPalette.tones.map((tone) => tone.id).toSet(),
        hasLength(12),
      );
    });

    test('the declared ids and paper values are exactly these', () {
      const expected = <String, int>{
        'neutral': 0xFFF4F1EA,
        'yellow': 0xFFE9EFA5,
        'pink': 0xFFF2C5D9,
        'lavender': 0xFFDCD0E8,
        'blue': 0xFFBDE5EA,
        'peach': 0xFFF5D0B9,
        'sage': 0xFFC9DDC4,
        'mint': 0xFFC5E5D8,
        'powder': 0xFFCDDDF3,
        'rose': 0xFFE7C2C0,
        'apricot': 0xFFF0DFB6,
        'slate': 0xFFD7DCE3,
      };
      final actual = {
        for (final tone in SynapsePaperPalette.tones)
          tone.id: tone.paper.toARGB32(),
      };
      expect(actual, expected);
    });

    test('every tone is a distinct paper', () {
      final papers = {
        for (final tone in SynapsePaperPalette.tones) tone.paper.toARGB32(),
      };
      expect(papers, hasLength(12));

      final inks = {
        for (final tone in SynapsePaperPalette.tones) tone.ink.toARGB32(),
      };
      expect(inks, hasLength(12));
    });
  });

  group('resolving a stored id', () {
    test('every declared id resolves to its own tone', () {
      for (final tone in SynapsePaperPalette.tones) {
        expect(SynapsePaperTone.byId(tone.id), tone);
      }
    });

    test('nothing else does, and each falls back to neutral', () {
      for (final id in <String?>[null, '', 'chartreuse', 'Yellow', ' yellow']) {
        expect(
          SynapsePaperTone.byId(id),
          SynapsePaperTone.neutral,
          reason: 'id: $id',
        );
      }
      expect(SynapsePaperTone.fallback, SynapsePaperTone.neutral);
    });
  });

  group('the ink', () {
    test('clears the body-text contrast floor on every tone', () {
      final floor = ContrastFloor.body.minimum;
      for (final tone in SynapsePaperPalette.tones) {
        final ratio = contrastRatio(tone.ink, tone.paper);
        expect(
          ratio,
          greaterThanOrEqualTo(floor),
          reason: '${tone.id}: ${ratio.toStringAsFixed(2)}:1',
        );
      }
    });

    test('is darker than its paper, in all three channels', () {
      for (final tone in SynapsePaperPalette.tones) {
        expect(tone.ink.r, lessThan(tone.paper.r), reason: tone.id);
        expect(tone.ink.g, lessThan(tone.paper.g), reason: tone.id);
        expect(tone.ink.b, lessThan(tone.paper.b), reason: tone.id);
      }
    });

    test('the quiet text clears the body floor on every tone', () {
      for (final tone in SynapsePaperPalette.tones) {
        final ratio = contrastRatio(tone.mutedInk, tone.paper);
        expect(
          ratio,
          greaterThanOrEqualTo(ContrastFloor.body.minimum),
          reason: '${tone.id}: ${ratio.toStringAsFixed(2)}:1',
        );
      }
    });

    test('the editor selection is a wash of the ink, not the ink itself', () {
      expect(SynapsePaperTone.selectionWash, greaterThan(0));
      expect(SynapsePaperTone.selectionWash, lessThan(0.5));
    });
  });

  group('the fold a tone implies', () {
    test('the back of every sheet is a darker shade of its own paper', () {
      for (final tone in SynapsePaperPalette.tones) {
        expect(tone.back, isNot(tone.paper), reason: tone.id);
        expect(tone.back.r, lessThan(tone.paper.r), reason: tone.id);
        expect(tone.back.g, lessThan(tone.paper.g), reason: tone.id);
        expect(tone.back.b, lessThan(tone.paper.b), reason: tone.id);

        expect(
          tone.back.computeLuminance(),
          lessThan(tone.paper.computeLuminance()),
        );
      }
    });

    test('the crease and its shadow are darker still, and distinct', () {
      for (final tone in SynapsePaperPalette.tones) {
        expect(
          tone.crease.computeLuminance(),
          lessThan(tone.back.computeLuminance()),
          reason: tone.id,
        );
        expect(
          tone.creaseShadow.computeLuminance(),
          lessThan(tone.back.computeLuminance()),
          reason: tone.id,
        );
        expect(tone.crease, isNot(tone.back), reason: tone.id);
        expect(tone.creaseShadow, isNot(tone.back), reason: tone.id);
      }
    });

    test('a coloured card does not reuse the theme-lifted fold', () {
      final colors = SynapseColors.of(SynapseTheme.darkScheme);
      for (final tone in SynapsePaperPalette.tones) {
        final themeLifted = SynapsePaper.back(tone.paper, colors);
        expect(
          tone.back,
          isNot(themeLifted),
          reason: '${tone.id}: the palette back must not be the dark-mode lift',
        );
      }
    });
  });
}
