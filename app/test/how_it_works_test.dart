library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/secret_store.dart';
import 'package:synapse_app/injection.dart';
import 'package:synapse_app/presentation/settings/settings_rows.dart';

import 'notes_flow_test.dart' show seedNote;
import 'support/nav_bar.dart' show locationOf;
import 'support/test_harness.dart';

void useTallScreen(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 1600);
  addTearDown(tester.view.reset);
}

const List<String> sections = [
  'Writing',
  'Finding',
  'Asking',
  'Two ways to answer',
  'Your data',
];

void main() {
  testWidgets('the page covers what a first run has to explain', (
    tester,
  ) async {
    useTallScreen(tester);
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database, initialLocation: '/settings/how-it-works');

    for (final section in sections) {
      expect(find.text(section), findsOneWidget, reason: section);
    }

    expect(find.textContaining('saves as you go'), findsOneWidget);
    expect(find.textContaining('words you type and the sense'), findsOneWidget);
    expect(find.textContaining('shows the passages it used'), findsOneWidget);
    expect(
      find.textContaining('extracted from your notes'),
      findsOneWidget,
      reason: 'the extractive mode is not explained',
    );
    expect(
      find.textContaining('with the same sources shown'),
      findsOneWidget,
      reason: 'the generated mode is not explained',
    );

    expect(find.textContaining('leaves the device'), findsOneWidget);
  });

  testWidgets('the key is offered, never required', (tester) async {
    useTallScreen(tester);
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database, initialLocation: '/settings/how-it-works');
    expect(find.text('Add an API key'), findsOneWidget);

    expect(find.byType(TextField), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('with a key configured, the page does not ask for one', (
    tester,
  ) async {
    useTallScreen(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    final store = InMemorySecretStore();
    await store.write(apiKeyStorageKey, 'sk-test-key');

    await pumpApp(
      tester,
      database,
      initialLocation: '/settings/how-it-works',
      secretStore: store,
    );

    expect(find.text('Add an API key'), findsNothing);

    expect(find.text('Two ways to answer'), findsOneWidget);
  });

  testWidgets('a key saved with generation off is not asked for again', (
    tester,
  ) async {
    useTallScreen(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    final store = InMemorySecretStore();
    await store.write(apiKeyStorageKey, 'sk-test-key');
    await store.write(answerGenerationEnabledStorageKey, 'false');

    await pumpApp(
      tester,
      database,
      initialLocation: '/settings/how-it-works',
      secretStore: store,
    );

    expect(find.text('Add an API key'), findsNothing);
  });

  testWidgets('the footer leads to the key page, which keeps the page below', (
    tester,
  ) async {
    useTallScreen(tester);
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database, initialLocation: '/settings/how-it-works');
    await tester.tap(find.text('Add an API key'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(locationOf(tester), '/settings/answer');
    expect(find.text('API key'), findsWidgets);

    await tester.tap(find.byTooltip('Back').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(locationOf(tester), '/settings/how-it-works');
  });

  testWidgets('the privacy link opens the page that explains the claim', (
    tester,
  ) async {
    useTallScreen(tester);
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database, initialLocation: '/settings/how-it-works');
    await tester.tap(find.text('Where your notes and key are kept'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(locationOf(tester), '/settings/privacy');
    expect(find.text('Where your notes live'), findsOneWidget);
  });

  testWidgets('the directory reaches it, and back returns', (tester) async {
    useTallScreen(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(database, id: 'note', title: 'A note', body: 'Body.');

    await pumpApp(tester, database, initialLocation: '/settings');
    final row = find.widgetWithText(SettingsRow, 'How Synapse works');
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(row);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(locationOf(tester), '/settings/how-it-works');
    expect(find.text('Two ways to answer'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(locationOf(tester), '/settings');
  });
}
