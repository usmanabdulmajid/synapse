library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

const _items = [
  GlassNavItem(icon: LucideIcons.file_text, label: 'Notes'),
  GlassNavItem(icon: LucideIcons.messages_square, label: 'Ask'),
  GlassNavItem(icon: LucideIcons.settings, label: 'Settings'),
];

Future<void> _pumpBar(WidgetTester tester, Brightness brightness) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: brightness == Brightness.dark
          ? SynapseTheme.dark
          : SynapseTheme.light,
      home: Scaffold(
        body: GlassNavBar(
          items: _items,
          selectedIndex: 0,
          onSelect: (_) {},
          onAddNote: () {},
        ),
      ),
    ),
  );
  await tester.pump();
}

List<Color> _fills(WidgetTester tester) => [
  for (final box in tester.widgetList<DecoratedBox>(
    find.descendant(
      of: find.byType(GlassNavBar),
      matching: find.byType(DecoratedBox),
    ),
  ))
    if (box.decoration case BoxDecoration(color: final color?)) color,
];

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('${brightness.name}: no backdrop filter is left in the bar', (
      tester,
    ) async {
      await _pumpBar(tester, brightness);
      expect(
        find.byType(BackdropFilter),
        findsNothing,
        reason: 'the bar still blurs the page behind it',
      );
    });

    testWidgets('${brightness.name}: every fill in the bar is opaque', (
      tester,
    ) async {
      await _pumpBar(tester, brightness);
      final fills = _fills(tester);
      expect(fills, isNotEmpty, reason: 'the bar paints no surface at all');
      for (final color in fills) {
        expect(
          color.a,
          1,
          reason: 'the bar still paints a translucent layer: $color',
        );
      }
    });

    testWidgets('${brightness.name}: both elements are the theme surface', (
      tester,
    ) async {
      await _pumpBar(tester, brightness);
      final surface = brightness == Brightness.dark
          ? SynapseColors.dark().surface
          : SynapseColors.light().surface;
      final surfaces = _fills(tester).where((color) => color == surface);
      expect(
        surfaces,
        hasLength(2),
        reason:
            'the pill and the add button do not both paint the surface role',
      );
    });
  }
}
