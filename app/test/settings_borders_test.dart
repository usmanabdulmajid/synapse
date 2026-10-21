library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/presentation/settings/settings_rows.dart';

import 'support/test_harness.dart';

SettingsRow sampleRow({
  String title = 'Answer generation',
  String? subtitle = 'Configure your API key',
  IconData icon = LucideIcons.sparkles,
  Widget? trailing,
  bool showBorder = true,
  VoidCallback? onTap,
}) {
  return SettingsRow(
    icon: icon,
    title: title,
    subtitle: subtitle,
    trailing: trailing,
    showBorder: showBorder,
    onTap: onTap ?? () {},
  );
}

Future<void> pumpSurface(
  WidgetTester tester,
  Widget child, {
  Brightness brightness = Brightness.light,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: brightness == Brightness.light
          ? SynapseTheme.light
          : SynapseTheme.dark,

      themeAnimationDuration: Duration.zero,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(SynapseSpacing.lg),
          child: child,
        ),
      ),
    ),
  );
}

Finder rowOutline(Finder scope) => find.descendant(
  of: scope,
  matching: find.byWidgetPredicate(
    (widget) =>
        widget is DecoratedBox &&
        widget.position == DecorationPosition.foreground &&
        widget.decoration is BoxDecoration &&
        (widget.decoration as BoxDecoration).border != null,
  ),
);

Material groupMaterial(WidgetTester tester) => tester.widget<Material>(
  find
      .descendant(
        of: find.byType(SettingsGroup),
        matching: find.byType(Material),
      )
      .first,
);

InkWell rowInk(WidgetTester tester, Finder row) => tester.widget<InkWell>(
  find.descendant(of: row, matching: find.byType(InkWell)).first,
);

RoundedRectangleBorder groupShape(WidgetTester tester) {
  final shape = groupMaterial(tester).shape;
  expect(shape, isA<RoundedRectangleBorder>());
  return shape! as RoundedRectangleBorder;
}

Color dividerColour(Brightness brightness) => SynapseColors.of(
  brightness == Brightness.light
      ? SynapseTheme.lightScheme
      : SynapseTheme.darkScheme,
).outlineHairline;

void main() {
  testWidgets('a standalone row owns one border, with its surface radius', (
    tester,
  ) async {
    await pumpSurface(tester, sampleRow());

    final row = find.byType(SettingsRow);
    expect(row, findsOneWidget);
    expect(
      rowOutline(row),
      findsOneWidget,
      reason: 'a standalone row must be an outlined surface',
    );

    final box =
        tester.widget<DecoratedBox>(rowOutline(row)).decoration
            as BoxDecoration;
    final border = box.border! as Border;
    expect(border.top.color, dividerColour(Brightness.light));
    expect(border.top.width, SynapseGlass.hairline);
    expect(
      box.borderRadius,
      BorderRadius.circular(SynapseRadius.xxl),
      reason: 'the outline must follow the surface radius, not a new one',
    );

    expect(tester.getSize(row).height, greaterThanOrEqualTo(44));
  });

  testWidgets('a standalone row clips its splash to its own corner', (
    tester,
  ) async {
    await pumpSurface(tester, sampleRow());

    final row = find.byType(SettingsRow);
    final ink = rowInk(tester, row);
    expect(
      ink.borderRadius,
      BorderRadius.circular(SynapseRadius.xxl),
      reason:
          'the ink must follow the standalone border, not spill past its '
          'rounded corners',
    );
    expect(ink.onTap, isNotNull);
  });

  testWidgets('a group owns the border and suppresses its children', (
    tester,
  ) async {
    await pumpSurface(
      tester,
      SettingsGroup(
        children: [
          sampleRow(title: 'Answer generation'),
          sampleRow(
            title: 'Search & indexing',
            subtitle:
                'Keep every note searchable by meaning, including the ones with '
                'a much longer subtitle than the row next to them.',
            icon: LucideIcons.search,
            trailing: const Icon(LucideIcons.chevron_right),
          ),
        ],
      ),
    );

    final group = find.byType(SettingsGroup);
    expect(group, findsOneWidget);
    expect(
      rowOutline(group),
      findsNothing,
      reason: 'a grouped row must not paint a second rounded rectangle',
    );

    final shape = groupShape(tester);
    expect(shape.side.color, dividerColour(Brightness.light));
    expect(shape.side.width, SynapseGlass.hairline);
    expect(shape.borderRadius, BorderRadius.circular(SynapseRadius.xxl));

    final divider = tester.widget<Divider>(find.byType(Divider).first);
    expect(
      shape.side.color,
      divider.color,
      reason: 'the group border must reuse the divider colour',
    );

    final groupRect = tester.getRect(group);
    final rows = find.byType(SettingsRow);
    for (var index = 0; index < rows.evaluate().length; index++) {
      expect(
        rowInk(tester, rows.at(index)).borderRadius,
        isNull,
        reason: 'grouped rows must not clip their own splash',
      );
      final rowRect = tester.getRect(rows.at(index));
      expect(rowRect.top, greaterThanOrEqualTo(groupRect.top));
      expect(rowRect.bottom, lessThanOrEqualTo(groupRect.bottom));
    }
  });

  testWidgets('a single-row group still has one border, not two', (
    tester,
  ) async {
    await pumpSurface(
      tester,
      SettingsGroup(children: [sampleRow(title: 'Only row')]),
    );

    expect(find.byType(SettingsRow), findsOneWidget);
    expect(rowOutline(find.byType(SettingsGroup)), findsNothing);
    expect(groupShape(tester).side.width, SynapseGlass.hairline);
  });

  testWidgets('showBorder: false opts a standalone row out', (tester) async {
    await pumpSurface(tester, sampleRow(showBorder: false));

    expect(rowOutline(find.byType(SettingsRow)), findsNothing);
  });

  testWidgets('the border colour follows the theme in both modes', (
    tester,
  ) async {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      await pumpSurface(
        tester,
        Column(
          children: [
            sampleRow(title: 'Standalone'),
            const SizedBox(height: SynapseSpacing.md),
            SettingsGroup(children: [sampleRow(title: 'Grouped')]),
          ],
        ),
        brightness: brightness,
      );

      final rowBorder =
          tester
                  .widget<DecoratedBox>(
                    rowOutline(find.byType(SettingsRow).first),
                  )
                  .decoration
              as BoxDecoration;
      expect(
        (rowBorder.border! as Border).top.color,
        dividerColour(brightness),
        reason: 'the standalone outline is not the theme role',
      );
      expect(
        groupShape(tester).side.color,
        dividerColour(brightness),
        reason: 'the group outline is not the theme role',
      );
    }
  });

  testWidgets('an empty group does not throw', (tester) async {
    await pumpSurface(tester, const SettingsGroup(children: []));

    expect(tester.takeException(), isNull);
    expect(find.byType(SettingsGroup), findsOneWidget);
  });

  testWidgets('the overview leaves borders to the right surface', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database, initialLocation: '/settings');

    final advanced = find.widgetWithText(SettingsRow, 'Advanced / Demo');
    expect(rowOutline(advanced), findsOneWidget);

    for (final title in [
      'Answer generation',
      'Search & indexing',
      'Notebook & data',
      'Privacy & storage',
    ]) {
      final row = find.widgetWithText(SettingsRow, title);
      expect(rowOutline(row), findsNothing, reason: title);
    }
    expect(find.byType(SettingsGroup), findsNWidgets(2));
    for (var index = 0; index < 2; index++) {
      final group = find.byType(SettingsGroup).at(index);
      expect(
        tester
            .widget<Material>(
              find.descendant(of: group, matching: find.byType(Material)).first,
            )
            .shape,
        isA<RoundedRectangleBorder>(),
        reason: 'group $index has no outer border',
      );
    }
  });
}
