library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

void main() {
  group('the WCAG ratio itself', () {
    test('matches the specification at the ends of the range', () {
      expect(
        contrastRatio(const Color(0xFF000000), const Color(0xFFFFFFFF)),
        closeTo(21, 0.01),
      );
      expect(
        contrastRatio(const Color(0xFF000000), const Color(0xFF000000)),
        1,
      );
    });

    test('is symmetric', () {
      const a = Color(0xFF123456);
      const b = Color(0xFFEDCBA9);
      expect(contrastRatio(a, b), contrastRatio(b, a));
    });

    test('splits the 4.5:1 floor where the specification does', () {
      expect(
        contrastRatio(const Color(0xFF767676), const Color(0xFFFFFFFF)),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrastRatio(const Color(0xFF777777), const Color(0xFFFFFFFF)),
        lessThan(4.5),
      );
    });
  });

  group('declared pairings', () {
    for (final scheme in [SynapseTheme.lightScheme, SynapseTheme.darkScheme]) {
      final mode = scheme.brightness.name;

      for (final pairing in SynapseContrast.all) {
        test('${pairing.name} clears its floor in $mode mode', () {
          expect(
            pairing.ratioIn(scheme),
            greaterThanOrEqualTo(pairing.floor.minimum),
            reason:
                '${pairing.name} is '
                '${pairing.ratioIn(scheme).toStringAsFixed(2)}:1 in $mode '
                'mode, below the ${pairing.floor.minimum}:1 floor for '
                '${pairing.floor.name}. Either pair different roles or report '
                'the seed as the finding.',
          );
        });
      }
    }

    test('every role either carries a floor or is deliberately unpaired', () {
      final paired = <ColorRole>{
        for (final pairing in SynapseContrast.all) ...[
          pairing.foreground,
          pairing.background,
        ],
      };
      final unpaired = ColorRole.values
          .where((role) => !paired.contains(role))
          .map((role) => role.name)
          .toSet();

      expect(unpaired, {'outlineHairline', 'scrim'});
    });

    test('reports every ratio, so the numbers can be checked', () {
      for (final scheme in [
        SynapseTheme.lightScheme,
        SynapseTheme.darkScheme,
      ]) {
        for (final pairing in SynapseContrast.all) {
          // ignore: avoid_print
          print(
            '${scheme.brightness.name.padRight(5)} '
            '${pairing.name.padRight(38)} '
            '${pairing.ratioIn(scheme).toStringAsFixed(2)}:1 '
            '(floor ${pairing.floor.minimum}:1)',
          );
        }
      }
    });
  });
}
