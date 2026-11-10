library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

class BarHarness {
  BarHarness(this.tester, {this.brightness = Brightness.light});

  final WidgetTester tester;
  final Brightness brightness;
  late StateSetter _rebuild;
  late int selected;

  static const items = [
    GlassNavItem(icon: LucideIcons.file_text, label: 'Notes'),
    GlassNavItem(icon: LucideIcons.messages_square, label: 'Ask'),
    GlassNavItem(icon: LucideIcons.settings, label: 'Settings'),
  ];

  Future<void> pump({int initial = 0}) async {
    selected = initial;
    await tester.pumpWidget(
      MaterialApp(
        theme: brightness == Brightness.dark
            ? SynapseTheme.dark
            : SynapseTheme.light,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              _rebuild = setState;
              return GlassNavBar(
                items: items,
                selectedIndex: selected,
                onSelect: (index) => setState(() => selected = index),
                onAddNote: () {},
              );
            },
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> select(int index) async {
    _rebuild(() => selected = index);
    await tester.pump();
  }

  Iterable<Icon> navIcons() => tester
      .widgetList<Icon>(
        find.descendant(
          of: find.byKey(navDestinationsKey),
          matching: find.byType(Icon),
        ),
      )
      .toList();

  Text? label(String destination) {
    final finder = find.text(destination);
    if (finder.evaluate().isEmpty) return null;
    return tester.widget<Text>(finder);
  }

  double labelOpacity(String destination) {
    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.text(destination),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    return fade.opacity.value;
  }
}

void main() {
  for (final brightness in Brightness.values) {
    final name = brightness.name;
    final colors = brightness == Brightness.dark
        ? SynapseColors.dark()
        : SynapseColors.light();

    group('in the $name theme', () {
      testWidgets('the current destination is the accent, the others are ink', (
        tester,
      ) async {
        final bar = BarHarness(tester, brightness: brightness);
        await bar.pump();
        final icons = bar.navIcons().toList();
        expect(icons, hasLength(3));

        expect(
          icons[0].color,
          colors.primary,
          reason: 'the current destination is not the accent',
        );
        for (final icon in icons.skip(1)) {
          expect(
            icon.color,
            colors.onSurfaceVariant,
            reason:
                '${icon.icon} is not the quiet ink an unselected item takes',
          );
        }

        await bar.select(1);
        await tester.pump(SynapseMotion.navLabel);
        final after = bar.navIcons().toList();
        expect(after[0].color, colors.onSurfaceVariant);
        expect(after[1].color, colors.primary);
      });

      testWidgets('the selected label is the accent too', (tester) async {
        final bar = BarHarness(tester, brightness: brightness);
        await bar.pump();
        final label = bar.label('Notes');
        expect(label, isNotNull);
        expect(
          label!.style?.color,
          colors.primary,
          reason: 'the label and the glyph of the current destination disagree',
        );
      });

      testWidgets('there is no selected fill or indicator behind the item', (
        tester,
      ) async {
        final bar = BarHarness(tester, brightness: brightness);
        await bar.pump();

        final materials = tester.widgetList<Material>(
          find.descendant(
            of: find.byKey(navDestinationsKey),
            matching: find.byType(Material),
          ),
        );
        for (final material in materials) {
          expect(
            material.color,
            SynapseGlass.none,
            reason: 'an item paints a fill behind itself',
          );
        }
      });
    });
  }

  group('the selected label animates in', () {
    testWidgets('out of nothing, sliding right, on one duration', (
      tester,
    ) async {
      final bar = BarHarness(tester);
      await bar.pump();
      expect(bar.label('Notes'), isNotNull);
      expect(bar.label('Ask'), isNull);

      await bar.select(1);
      await tester.pump(const Duration(milliseconds: 16));

      expect(bar.label('Ask'), isNotNull);
      expect(
        bar.labelOpacity('Ask'),
        inExclusiveRange(0, 1),
        reason: 'the arriving label is fully opaque or fully invisible',
      );

      double gapToIcon() {
        final icon = tester.getRect(
          find
              .descendant(
                of: navDestinationFinder('Ask'),
                matching: find.byType(Icon),
              )
              .first,
        );
        return tester.getTopLeft(find.text('Ask')).dx - icon.right;
      }

      final mid = gapToIcon();

      await tester.pump(SynapseMotion.navLabel);
      final settled = gapToIcon();
      expect(
        mid,
        lessThan(settled),
        reason:
            'the label did not slide in from the left: its gap to the icon was '
            '$mid and settled at $settled',
      );
      expect(bar.labelOpacity('Ask'), 1);

      expect(bar.label('Notes'), isNull);
    });

    testWidgets('the outgoing label fades and gives its space back', (
      tester,
    ) async {
      final bar = BarHarness(tester);
      await bar.pump();
      final iconBefore = tester.getCenter(
        find.descendant(
          of: navDestinationFinder('Notes'),
          matching: find.byType(Icon),
        ),
      );
      await bar.select(1);
      await tester.pump(const Duration(milliseconds: 16));
      expect(bar.label('Notes'), isNotNull);
      expect(bar.labelOpacity('Notes'), inExclusiveRange(0, 1));

      await tester.pump(SynapseMotion.navLabel);

      expect(bar.label('Notes'), isNull);
      expect(
        tester.getCenter(
          find.descendant(
            of: navDestinationFinder('Notes'),
            matching: find.byType(Icon),
          ),
        ),
        iconBefore,
        reason: 'the incoming label pushed its neighbour’s icon',
      );
    });
  });

  group('rapid changes', () {
    testWidgets('only the destination that is current keeps a label', (
      tester,
    ) async {
      final bar = BarHarness(tester);
      await bar.pump();
      await bar.select(1);
      await tester.pump(const Duration(milliseconds: 90));
      await bar.select(2);
      await tester.pump(const Duration(milliseconds: 60));
      await bar.select(0);
      await tester.pump(SynapseMotion.navLabel * 2);

      expect(bar.label('Notes'), isNotNull);
      expect(bar.label('Ask'), isNull);
      expect(bar.label('Settings'), isNull);
      expect(tester.takeException(), isNull);
    });
  });

  group('layout', () {
    testWidgets('the bar does not resize or overflow with a long label', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 800);
      addTearDown(tester.view.reset);
      late StateSetter rebuild;
      var selected = 0;
      const longItems = [
        GlassNavItem(icon: LucideIcons.file_text, label: 'Notes'),
        GlassNavItem(icon: LucideIcons.messages_square, label: 'Questions'),
        GlassNavItem(icon: LucideIcons.settings, label: 'Preferences'),
      ];
      await tester.pumpWidget(
        MaterialApp(
          theme: SynapseTheme.light,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                return GlassNavBar(
                  items: longItems,
                  selectedIndex: selected,
                  onSelect: (index) => setState(() => selected = index),
                  onAddNote: () {},
                );
              },
            ),
          ),
        ),
      );
      await tester.pump();

      final barBefore = tester.getRect(find.byType(GlassNavBar));
      final addBefore = tester.getRect(find.byTooltip('Add note'));
      for (final index in [1, 2, 0]) {
        rebuild(() => selected = index);
        await tester.pump(SynapseMotion.navLabel * 2);
        expect(tester.takeException(), isNull);
      }
      expect(
        tester.getRect(find.byType(GlassNavBar)),
        barBefore,
        reason: 'the bar changed size when the selection changed',
      );
      expect(
        tester.getRect(find.byTooltip('Add note')),
        addBefore,
        reason: 'the add button moved when the selection changed',
      );
    });
  });
}

Finder navDestinationFinder(String label) => find.bySemanticsLabel(label);
