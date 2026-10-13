library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/secret_store.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/injection.dart';
import 'package:synapse_app/main.dart';

import 'support/test_harness.dart';

Future<void> pumpSettings(
  WidgetTester tester,
  AppDatabase database, {
  String? storageMode,
}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        secretStoreProvider.overrideWithValue(InMemorySecretStore()),
        isPublicDemoProvider.overrideWithValue(false),
        storageModeProvider.overrideWithValue(storageMode),
      ],
      child: const SynapseApp(initialLocation: '/settings'),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> seedOneNote(AppDatabase database) async {
  await repositoryOf(createTestContainer(database)).saveNote(
    Note(
      id: 'probe',
      title: 'Probe note',
      body: 'The spare key is under the third flowerpot.',
      updatedAt: DateTime(2026, 10, 3),
      createdAt: DateTime(2026, 10, 3),
    ),
  );
}

Future<void> tapAction(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(OutlinedButton, label));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  testWidgets(
    'the indexing backlog is a count, and reaching zero needs no reload',
    (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedOneNote(database);

      await pumpSettings(tester, database);

      expect(find.textContaining('1 passage still to index'), findsOneWidget);

      await tapAction(tester, 'Index now');

      expect(find.textContaining('1 passage still to index'), findsNothing);
      expect(find.textContaining('Every passage is indexed'), findsOneWidget);
    },
  );

  group('the storage implementation in use', () {
    testWidgets('is named when the browser allowed real storage', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpSettings(tester, database, storageMode: 'opfsShared');

      expect(find.textContaining('opfsShared'), findsOneWidget);
      expect(
        find.textContaining('will be lost'),
        findsNothing,
        reason: 'real storage must not carry a warning about losing notes',
      );
    });

    testWidgets('a fallback that will not survive a restart says so', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpSettings(tester, database, storageMode: 'inMemory');

      expect(find.textContaining('inMemory'), findsOneWidget);
      expect(
        find.textContaining('notes will be lost when the tab closes'),
        findsOneWidget,
        reason: 'the browser gave no persistent storage, so it must be said',
      );
    });

    testWidgets('names no browser mode on a platform without one', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpSettings(tester, database);

      expect(find.textContaining('On this device'), findsOneWidget);
      expect(find.textContaining('browser storage mode'), findsNothing);
    });
  });

  group('the sample notebook', () {
    testWidgets('refuses to mix samples into a notebook with notes, and says '
        'why', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedOneNote(database);

      await pumpSettings(tester, database);
      await tapAction(tester, 'Load sample notebook');

      expect(find.textContaining('already has notes'), findsOneWidget);

      final repository = repositoryOf(createTestContainer(database));
      final notes = (await repository.listNotes()).valueOrNull!;
      expect(notes.map((note) => note.id), ['probe']);
      expect((await repository.getNote('demo-coffee')).valueOrNull, isNull);
    });

    testWidgets('loads into an empty notebook', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpSettings(tester, database);
      await tapAction(tester, 'Load sample notebook');

      expect(find.textContaining('Loaded 7 sample notes'), findsOneWidget);
      expect(find.textContaining('already has notes'), findsNothing);
    });
  });
}
