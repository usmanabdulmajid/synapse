library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/domain/entities.dart';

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

    expect(find.text('Synapse'), findsOneWidget);
    expect(find.text('No notes yet'), findsOneWidget);
  });

  testWidgets('a deep link to a single note lands on that note', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(database, 'house');

    await pumpAppAt(tester, database, '/notes/house');

    expect(find.text('Edit note'), findsOneWidget);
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

  testWidgets('a deep link to settings lands on settings', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpAppAt(tester, database, '/settings');

    expect(find.text('Settings'), findsWidgets);
    expect(find.text('Save key'), findsOneWidget);
  });

  testWidgets('an unknown deep link opens the app on the default', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpAppAt(tester, database, '/not-a-screen');

    expect(find.text('Synapse'), findsOneWidget);
    expect(find.text('No notes yet'), findsOneWidget);
  });

  testWidgets('navigating changes the location and the screen together', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpAppAt(tester, database, '/notes');
    expect(find.text('No notes yet'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Save key'), findsOneWidget);
    expect(find.text('No notes yet'), findsNothing);
  });
}
