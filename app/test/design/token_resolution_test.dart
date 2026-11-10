library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

void main() {
  group('colour roles', () {
    test('every declared role resolves in both modes', () {
      final light = SynapseColors.light();
      final dark = SynapseColors.dark();

      for (final role in ColorRole.values) {
        expect(
          light.resolve(role),
          role.resolve(SynapseTheme.lightScheme),
          reason: '${role.name} does not resolve to its declared light value',
        );
        expect(
          dark.resolve(role),
          role.resolve(SynapseTheme.darkScheme),
          reason: '${role.name} does not resolve to its declared dark value',
        );
      }
    });

    test('every resolved role is opaque', () {
      for (final role in ColorRole.values) {
        expect(
          SynapseColors.light().resolve(role).a,
          1,
          reason: '${role.name} is translucent in light mode',
        );
        expect(
          SynapseColors.dark().resolve(role).a,
          1,
          reason: '${role.name} is translucent in dark mode',
        );
      }
    });

    test('the two modes are genuinely different token sets', () {
      expect(SynapseColors.light(), isNot(SynapseColors.dark()));

      expect(
        SynapseColors.light().canvas.computeLuminance(),
        greaterThan(SynapseColors.dark().canvas.computeLuminance()),
      );
      expect(
        SynapseColors.light().onCanvas.computeLuminance(),
        lessThan(SynapseColors.dark().onCanvas.computeLuminance()),
      );
    });

    test('role names are unique', () {
      final names = ColorRole.values.map((role) => role.name).toList();
      expect(names.toSet(), hasLength(names.length));
    });

    test('both themes carry the tier, resolved from the theme scheme', () {
      expect(
        SynapseTheme.light.extension<SynapseColors>(),
        SynapseColors.of(SynapseTheme.lightScheme),
      );
      expect(
        SynapseTheme.dark.extension<SynapseColors>(),
        SynapseColors.of(SynapseTheme.darkScheme),
      );

      expect(
        SynapseColors.light(),
        SynapseTheme.light.extension<SynapseColors>(),
      );
      expect(
        SynapseColors.dark(),
        SynapseTheme.dark.extension<SynapseColors>(),
      );
    });

    test('the theme installs the approved palette', () {
      expect(SynapseTheme.lightScheme, SynapseSchemes.light);
      expect(SynapseTheme.darkScheme, SynapseSchemes.dark);
      expect(
        SynapseTheme.lightScheme.primary,
        isNot(ColorScheme.fromSeed(seedColor: synapseSeed).primary),
        reason:
            'the approved palette overrides the generated scheme; if these '
            'match, the palette is no longer being applied',
      );
      expect(SynapseTheme.light.useMaterial3, isTrue);
      expect(SynapseTheme.dark.useMaterial3, isTrue);
      expect(SynapseTheme.light.colorScheme, SynapseTheme.lightScheme);
      expect(SynapseTheme.dark.colorScheme, SynapseTheme.darkScheme);
      expect(SynapseTheme.light.extensions, hasLength(1));
      expect(SynapseTheme.dark.extensions, hasLength(1));
    });

    test(
      'a bare scheme derives a tier from that scheme, not from the theme',
      () {
        final bare = ColorScheme.fromSeed(seedColor: synapseSeed);
        final derived = SynapseColors.of(bare);
        expect(derived.canvas, bare.surface);
        expect(derived.primary, bare.primary);
        expect(derived.onSurfaceVariant, bare.onSurfaceVariant);
        expect(derived, isNot(SynapseColors.of(SynapseTheme.lightScheme)));
      },
    );
  });

  group('reading the tier from a context', () {
    testWidgets('takes the tier a theme carries', (tester) async {
      late SynapseColors read;
      await tester.pumpWidget(
        MaterialApp(
          theme: SynapseTheme.light,
          home: Builder(
            builder: (context) {
              read = context.synapseColors;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(read, SynapseColors.light());
    });

    testWidgets('derives one when a theme carries no tier', (tester) async {
      late SynapseColors read;
      final bareScheme = ColorScheme.fromSeed(seedColor: synapseSeed);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(colorScheme: bareScheme),
          home: Builder(
            builder: (context) {
              read = context.synapseColors;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(read.canvas, bareScheme.surface);
      expect(read, isNot(SynapseColors.light()));
    });
  });

  group('scales', () {
    test('every declared step is present once, and ladders ascend', () {
      for (final scale in SynapseScales.all) {
        expect(
          scale.steps,
          isNotEmpty,
          reason: '${scale.name} declares no steps',
        );
        final names = scale.steps.map((step) => step.name).toList();
        expect(
          names.toSet(),
          hasLength(names.length),
          reason: '${scale.name} declares a step name twice',
        );
        for (final step in scale.steps) {
          expect(
            step.value,
            greaterThanOrEqualTo(0),
            reason: '${scale.name}.${step.name} is negative',
          );
        }
        if (scale.ordered) {
          for (var i = 1; i < scale.steps.length; i++) {
            expect(
              scale.steps[i].value,
              greaterThan(scale.steps[i - 1].value),
              reason:
                  '${scale.name} is not ascending at ${scale.steps[i].name}',
            );
          }
        }
      }
    });

    test('the inventory is exactly the published ladder', () {
      const expected = <String, Map<String, double>>{
        'spacing': {
          'none': 0,
          'xs': 4,
          'sm': 8,
          'md': 12,
          'lg': 16,
          'xl': 20,
          'xxl': 24,
          'xxxl': 28,
          'huge': 32,
        },
        'radius': {
          'none': 0,
          'xs': 2,
          'sm': 4,
          'md': 8,
          'lg': 12,
          'xl': 14,
          'xxl': 16,
          'xxxl': 28,
          'full': 999,
        },
        'type': {
          'xs': 11,
          'sm': 12,
          'md': 14,
          'lg': 16,
          'xl': 20,
          'xxl': 24,
          'xxxl': 32,
        },
        'sizing': {
          'glyphSm': 16,
          'glyphMd': 24,
          'glyphLg': 48,
          'controlSm': 32,
          'controlMd': 40,
          'controlLg': 48,
          'barSm': 56,
          'barLg': 64,
          'tapTargetMin': 48,

          'toolbarHeight': 56,
          'toolbarKey': 48,

          'readingWidth': 720,
          'fieldSm': 160,

          'imageMax': 480,

          'selectionIndicator': 32,
          'selectionIndicatorInner': 20,
          'selectionIndicatorGlyph': 18,
          'selectionIndicatorRing': 1.5,
        },
      };

      final actual = <String, Map<String, double>>{
        for (final scale in SynapseScales.all)
          scale.name: {for (final step in scale.steps) step.name: step.value},
      };

      expect(actual, expected);
      expect(
        SynapseScales.all.map((scale) => scale.name).toList(),
        expected.keys.toList(),
      );
    });

    test('every declared step has a declare-and-consume path', () {
      Map<String, double> inventoryOf(TokenScale scale) => {
        for (final step in scale.steps) step.name: step.value,
      };

      final spacing = inventoryOf(SynapseScales.spacing);
      for (final step in SynapseSpacing.steps) {
        expect(spacing[step.name], step.value);
        expect(EdgeInsets.all(step.value).left, step.value);
      }

      final radius = inventoryOf(SynapseScales.radius);
      for (final step in SynapseRadius.steps) {
        expect(radius[step.name], step.value);
        expect(BorderRadius.circular(step.value).topLeft.x, step.value);
      }

      final type = inventoryOf(SynapseScales.type);
      for (final step in SynapseTypeScale.steps) {
        expect(type[step.name], step.value);
        expect(TextStyle(fontSize: step.value).fontSize, step.value);
      }

      final sizing = inventoryOf(SynapseScales.sizing);
      for (final step in SynapseSizing.steps) {
        expect(sizing[step.name], step.value);
        expect(SizedBox(height: step.value).height, step.value);
      }
    });

    test('the state layers are opacity over a base colour, never a fill', () {
      const base = SynapsePaletteLight.primary;
      expect(SynapseStateLayers.hover, lessThan(SynapseStateLayers.focus));
      expect(SynapseStateLayers.focus, lessThan(SynapseStateLayers.pressed));
      for (final opacity in [
        SynapseStateLayers.hover,
        SynapseStateLayers.focus,
        SynapseStateLayers.pressed,
      ]) {
        final layer = SynapseStateLayers.over(base, opacity);
        expect(layer.r, base.r);
        expect(layer.g, base.g);
        expect(layer.b, base.b);
        expect(layer.a, opacity);
      }
    });
  });
}
