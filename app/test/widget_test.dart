import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:synapse_app/presentation/settings/settings_rows.dart';

import 'support/nav_bar.dart';
import 'support/test_harness.dart';

void main() {
  testWidgets('boots into an empty notebook', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database);

    expect(find.widgetWithText(AppBar, 'Notes'), findsOneWidget);
    expect(find.text('No notes yet'), findsOneWidget);

    expect(navAddButton(), findsOneWidget);
  });

  testWidgets('all three destinations are reachable', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database);

    expect(navDestination('Ask'), findsOneWidget);
    expect(navDestination('Settings'), findsOneWidget);
    expect(navDestination('Notes'), findsOneWidget);

    await tapTab(tester, 'Ask');

    expect(find.text('Ask your notebook'), findsOneWidget);
    expect(find.text('Ask your notes a question'), findsOneWidget);
  });

  testWidgets('the extractive answerer is disclosed on the ask screen', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database);
    await tapTab(tester, 'Ask');

    expect(find.text('Extracted from your notes'), findsOneWidget);
  });

  testWidgets('the settings directory leads to the key and to privacy', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await pumpApp(tester, database);
    await tapTab(tester, 'Settings');

    expect(find.text('Configure your notebook.'), findsOneWidget);
    expect(find.text('API key'), findsNothing);

    await tester.tap(find.widgetWithText(SettingsRow, 'Answer generation'));

    await tester.pumpAndSettle();

    expect(find.text('API key'), findsOneWidget);
    expect(find.text('Save key'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(SettingsRow, 'Privacy & storage'));
    await tester.pumpAndSettle();

    expect(find.textContaining('no secure storage'), findsOneWidget);
  });

  testWidgets('the settings directory exposes indexing and the sample data', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database);
    await tapTab(tester, 'Settings');

    await tester.tap(find.widgetWithText(SettingsRow, 'Search & indexing'));
    await tester.pumpAndSettle();
    expect(find.text('Index now'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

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

    await tester.ensureVisible(advanced);
    await tester.pumpAndSettle();
    await tester.tap(advanced);
    await tester.pumpAndSettle();
    expect(find.text('Load sample notes'), findsOneWidget);
    expect(find.text('Replace with sample notes'), findsOneWidget);
  });
}
