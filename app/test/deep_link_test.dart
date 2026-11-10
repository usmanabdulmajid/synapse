library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/domain/entities.dart';

import 'support/nav_bar.dart';
import 'support/test_harness.dart';

Future<void> pumpAppAt(
  WidgetTester tester,
  AppDatabase database,
  String location,
) => pumpApp(tester, database, initialLocation: location);

Future<void> seedNote(AppDatabase database, String id) async {
  final repository = repositoryOf(createTestContainer(database));
  await repository.saveNote(
    Note(
      id: id,
      title: 'House',
      body: 'The spare key is under the third flowerpot.',
      updatedAt: DateTime(2026, 10, 3),
      createdAt: DateTime(2026, 10, 3),
    ),
  );
}

void main() {
  testWidgets('a deep link to the notes list lands on the notes list', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpAppAt(tester, database, '/notes');

    expect(find.widgetWithText(AppBar, 'Notes'), findsOneWidget);
    expect(find.text('No notes yet'), findsOneWidget);
  });

  testWidgets('a deep link to a single note lands on that note', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(database, 'house');

    await pumpAppAt(tester, database, '/notes/house');

    expect(find.byTooltip('Close note'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'House'), findsOneWidget);
    expect(find.text('Notes'), findsNothing);
  });

  testWidgets('a deep link to ask lands on ask', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpAppAt(tester, database, '/ask');

    expect(find.text('Ask'), findsWidgets);
    expect(find.text('Ask your notebook'), findsOneWidget);
  });

  testWidgets('a deep link to settings lands on the settings overview', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpAppAt(tester, database, '/settings');

    expect(find.text('Settings'), findsWidgets);
    expect(find.text('Configure your notebook.'), findsOneWidget);
    for (final row in [
      'Answer generation',
      'Search & indexing',
      'Notebook & data',
      'Privacy & storage',
      'How Synapse works',
      'Advanced / Demo',
    ]) {
      final finder = find.text(row);
      if (finder.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          finder,
          200,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
      }
      expect(finder, findsOneWidget, reason: row);
    }
    expect(find.text('Save key'), findsNothing);
    expect(find.text('Load sample notes'), findsNothing);
    expect(find.text('Clear all notes'), findsNothing);
  });

  testWidgets('a deep link to a settings page opens that page, not the tab', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpAppAt(tester, database, '/settings/answer');

    expect(find.text('Answer generation'), findsWidgets);
    expect(find.text('API key'), findsOneWidget);
    expect(find.text('Save key'), findsOneWidget);

    expect(find.text('Configure your notebook.'), findsNothing);
  });

  testWidgets('a deep link to the data page opens it without touching notes', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(database, 'house');

    await pumpAppAt(tester, database, '/settings/data');

    expect(find.text('Backup & restore'), findsOneWidget);
    expect(find.text('Clear all notes'), findsOneWidget);

    final notes = await repositoryOf(createTestContainer(database)).listNotes();
    expect(notes.valueOrNull, hasLength(1));
  });

  testWidgets('an unknown deep link opens the app on the default', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpAppAt(tester, database, '/not-a-screen');

    expect(find.widgetWithText(AppBar, 'Notes'), findsOneWidget);
    expect(find.text('No notes yet'), findsOneWidget);
  });

  testWidgets('navigating changes the location and the screen together', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpAppAt(tester, database, '/notes');
    expect(find.text('No notes yet'), findsOneWidget);

    await tapNavDestination(tester, navDestination('Settings'));

    expect(find.text('Configure your notebook.'), findsOneWidget);
    expect(find.text('No notes yet'), findsNothing);
  });
}
