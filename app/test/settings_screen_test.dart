library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/secret_store.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/injection.dart';
import 'package:synapse_app/main.dart';
import 'package:synapse_app/presentation/settings/settings_rows.dart';

import 'support/test_harness.dart';
import 'support/strings.dart';

Future<void> pumpSettings(
  WidgetTester tester,
  AppDatabase database, {
  String? storageMode,
  String location = '/settings',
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
      child: SynapseApp(initialLocation: location),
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

Future<void> tapRow(WidgetTester tester, String label) async {
  final row = find.widgetWithText(SettingsRow, label);
  await tester.ensureVisible(row);
  await tester.tap(row);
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

      await pumpSettings(tester, database, location: '/settings/indexing');

      expect(find.textContaining('1 passage still to index'), findsOneWidget);

      await tapRow(tester, 'Index now');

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

      await pumpSettings(
        tester,
        database,
        storageMode: 'opfsShared',
        location: '/settings/privacy',
      );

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

      await pumpSettings(
        tester,
        database,
        storageMode: 'inMemory',
        location: '/settings/privacy',
      );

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

      await pumpSettings(tester, database, location: '/settings/privacy');

      expect(find.textContaining('On this device'), findsOneWidget);
      expect(find.textContaining('browser storage mode'), findsNothing);
    });
  });

  group('the sample notes', () {
    testWidgets('refuses to mix samples into a library with notes, and says '
        'why', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedOneNote(database);

      await pumpSettings(tester, database, location: '/settings/advanced');
      await tapRow(tester, 'Load sample notes');

      expect(find.text(englishStrings.errorDemoConflict), findsOneWidget);

      final repository = repositoryOf(createTestContainer(database));
      final notes = (await repository.listNotes()).valueOrNull!;
      expect(notes.map((note) => note.id), ['probe']);
      expect((await repository.getNote('demo-coffee')).valueOrNull, isNull);
    });

    testWidgets('loads into an empty library', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpSettings(tester, database, location: '/settings/advanced');
      await tapRow(tester, 'Load sample notes');

      expect(find.textContaining('Loaded 7 sample notes'), findsOneWidget);
      expect(find.text(englishStrings.errorDemoConflict), findsNothing);
    });

    testWidgets('replacing asks before it deletes anything', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedOneNote(database);

      await pumpSettings(tester, database, location: '/settings/advanced');
      await tapRow(tester, 'Replace with sample notes');

      expect(find.text('Replace your notebook?'), findsOneWidget);
      final repository = repositoryOf(createTestContainer(database));
      final before = (await repository.listNotes()).valueOrNull!;
      expect(before.map((note) => note.id), ['probe']);

      await tester.tap(find.widgetWithText(FilledButton, 'Replace notes'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.textContaining('Loaded 7 sample notes'), findsOneWidget);
      final after = (await repository.listNotes()).valueOrNull!;
      expect(after, hasLength(7));
      expect(after.map((note) => note.id), isNot(contains('probe')));
    });

    testWidgets('replacing can be cancelled without touching the notebook', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedOneNote(database);

      await pumpSettings(tester, database, location: '/settings/advanced');
      await tapRow(tester, 'Replace with sample notes');

      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final repository = repositoryOf(createTestContainer(database));
      final notes = (await repository.listNotes()).valueOrNull!;
      expect(notes.map((note) => note.id), ['probe']);
    });
  });
}
