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

Finder outlines(Finder scope) => find.descendant(
  of: scope,
  matching: find.byWidgetPredicate((widget) {
    if (widget is! DecoratedBox) return false;
    final decoration = widget.decoration;
    if (decoration is! BoxDecoration) return false;
    final border = decoration.border;
    if (border is! Border) return false;
    return border.top.width > 0 && border.left.width > 0;
  }),
);

Color surfaceColour(Brightness brightness) =>
    (brightness == Brightness.light
            ? SynapseColors.light()
            : SynapseColors.dark())
        .surface;

Color dividerColour(Brightness brightness) =>
    (brightness == Brightness.light
            ? SynapseColors.light()
            : SynapseColors.dark())
        .outlineHairline;

List<Color?> fillsOf(WidgetTester tester, Finder scope) => [
  for (final material in tester.widgetList<Material>(
    find.descendant(of: scope, matching: find.byType(Material)),
  ))
    material.color,
];

Color? fillOf(WidgetTester tester, Finder scope) {
  for (final color in fillsOf(tester, scope)) {
    if (color != null) return color;
  }
  return null;
}

InkWell rowInk(WidgetTester tester, Finder row) => tester.widget<InkWell>(
  find.descendant(of: row, matching: find.byType(InkWell)).first,
);

void main() {
  testWidgets('a standalone row is a quiet surface, not an outlined box', (
    tester,
  ) async {
    await pumpSurface(tester, sampleRow());

    final row = find.byType(SettingsRow);
    expect(row, findsOneWidget);
    expect(
      outlines(find.byType(Scaffold)),
      findsNothing,
      reason: 'a list row must not be drawn as a box',
    );
    expect(
      fillOf(tester, row),
      surfaceColour(Brightness.light),
      reason: 'the standalone row does not paint the quiet surface',
    );

    expect(tester.getSize(row).height, greaterThanOrEqualTo(44));
  });

  testWidgets('a standalone row clips its splash to the surface corner', (
    tester,
  ) async {
    await pumpSurface(tester, sampleRow());

    final row = find.byType(SettingsRow);
    final ink = rowInk(tester, row);
    expect(
      ink.borderRadius,
      BorderRadius.circular(SynapseRadius.xxl),
      reason: 'the ink must follow the row\'s corner, not spill past it',
    );
    expect(ink.onTap, isNotNull);

    final material = tester.widget<Material>(
      find.descendant(of: row, matching: find.byType(Material)).first,
    );
    expect(
      material.borderRadius,
      BorderRadius.circular(SynapseRadius.xxl),
      reason: 'the surface and the ink must share one corner',
    );
  });

  testWidgets('a group is one surface with no outline, and suppresses its '
      'children\'s surfaces', (tester) async {
    await pumpSurface(
      tester,
      SettingsGroup(
        children: [
          sampleRow(title: 'Answer generation'),
          sampleRow(
            title: 'Search & indexing',
            subtitle:
                'Keep every note ready for word-vector search, including the '
                'ones with a much longer subtitle than the row next to them.',
            icon: LucideIcons.search,
            trailing: const Icon(LucideIcons.chevron_right),
          ),
        ],
      ),
    );

    final group = find.byType(SettingsGroup);
    expect(group, findsOneWidget);
    expect(
      outlines(group),
      findsNothing,
      reason: 'the group must not draw a box around the list',
    );

    expect(fillsOf(tester, group).whereType<Color>().toList(), [
      surfaceColour(Brightness.light),
    ], reason: 'one surface for the group, not one per row');

    final divider = tester.widget<Divider>(find.byType(Divider).first);
    expect(
      divider.color,
      dividerColour(Brightness.light),
      reason: 'the separator is not the divider role',
    );
    expect(divider.thickness, SynapseGlass.hairline);
  });

  testWidgets('a single-row group still paints one surface, not two', (
    tester,
  ) async {
    await pumpSurface(
      tester,
      SettingsGroup(children: [sampleRow(title: 'Only row')]),
    );

    expect(fillsOf(tester, find.byType(SettingsGroup)).whereType<Color>(), [
      surfaceColour(Brightness.light),
    ]);

    expect(find.byType(Divider), findsNothing);
  });

  testWidgets('showBorder: false opts a standalone row out of its surface', (
    tester,
  ) async {
    await pumpSurface(tester, sampleRow(showBorder: false));

    expect(
      fillOf(tester, find.byType(SettingsRow)),
      isNull,
      reason: 'the row painted a surface it was told not to',
    );
    expect(outlines(find.byType(SettingsRow)), findsNothing);
  });

  testWidgets('the surface and the separator follow the theme in both modes', (
    tester,
  ) async {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      await pumpSurface(
        tester,
        Column(
          children: [
            sampleRow(title: 'Standalone'),
            const SizedBox(height: SynapseSpacing.md),

            SettingsGroup(
              children: [
                sampleRow(title: 'Grouped'),
                sampleRow(title: 'Also grouped'),
              ],
            ),
          ],
        ),
        brightness: brightness,
      );

      expect(
        fillOf(tester, find.byType(SettingsRow).first),
        surfaceColour(brightness),
        reason: 'the standalone surface is not the theme role in $brightness',
      );
      expect(
        fillOf(tester, find.byType(SettingsGroup)),
        surfaceColour(brightness),
        reason: 'the group surface is not the theme role in $brightness',
      );
      expect(
        tester.widget<Divider>(find.byType(Divider).first).color,
        dividerColour(brightness),
        reason: 'the separator is not the divider role in $brightness',
      );
    }
  });

  testWidgets('an empty group does not throw', (tester) async {
    await pumpSurface(tester, const SettingsGroup(children: []));

    expect(tester.takeException(), isNull);
    expect(find.byType(SettingsGroup), findsOneWidget);
  });

  testWidgets('the overview boxes nothing, and groups every everyday row', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database, initialLocation: '/settings');

    final advanced = find.widgetWithText(SettingsRow, 'Advanced / Demo');

    await tester.scrollUntilVisible(
      advanced,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(fillOf(tester, advanced), surfaceColour(Brightness.light));
    expect(outlines(advanced), findsNothing);

    for (final title in [
      'Answer generation',
      'Search & indexing',
      'Notebook & data',
      'Privacy & storage',
    ]) {
      final row = find.widgetWithText(SettingsRow, title);
      expect(outlines(row), findsNothing, reason: title);
    }
    expect(find.byType(SettingsGroup), findsNWidgets(2));
    for (var index = 0; index < 2; index++) {
      final group = find.byType(SettingsGroup).at(index);
      expect(outlines(group), findsNothing, reason: 'group $index is boxed');
      expect(fillOf(tester, group), surfaceColour(Brightness.light));
    }
  });
}
