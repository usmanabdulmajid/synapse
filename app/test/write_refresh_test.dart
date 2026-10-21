library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/sample_notes.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/notebook_file_store.dart';
import 'package:synapse_app/presentation/settings/settings_rows.dart';
import 'package:synapse_core/synapse_core.dart';

import 'support/file_store_fake.dart';
import 'support/nav_bar.dart';
import 'support/test_harness.dart';

void useTallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(navDestination(label));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));

  await tester.pump(const Duration(milliseconds: 200));
}

Future<void> openSettingsPage(WidgetTester tester, String title) async {
  final row = find.widgetWithText(SettingsRow, title);
  await tester.ensureVisible(row);
  await tester.tap(row);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 200));
}

Future<void> pressSettingsRow(WidgetTester tester, String label) async {
  final row = find.widgetWithText(SettingsRow, label);
  await tester.ensureVisible(row);
  await tester.tap(row);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 200));
}

Future<void> leaveSettingsPage(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Back'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> seedProbeNote(AppDatabase database) =>
    repositoryOf(createTestContainer(database))
        .saveNote(
          Note(
            id: 'probe',
            title: 'Probe note',
            body: 'The spare key is under the third flowerpot.',
            updatedAt: DateTime(2026, 10, 3),
            createdAt: DateTime(2026, 10, 3),
          ),
        )
        .then((_) {});

List<String> listedTitles(WidgetTester tester) => [
  for (final card in tester.widgetList<NoteCard>(find.byType(NoteCard)))
    card.title,
];

void main() {
  testWidgets('replacing the notebook with the sample updates the list', (
    tester,
  ) async {
    useTallSurface(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedProbeNote(database);

    await pumpApp(tester, database);

    expect(listedTitles(tester), ['Probe note']);

    await openTab(tester, 'Settings');
    await openSettingsPage(tester, 'Advanced / Demo');
    await pressSettingsRow(tester, 'Replace with sample notes');

    await tester.tap(find.widgetWithText(FilledButton, 'Replace notes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await leaveSettingsPage(tester);

    await openTab(tester, 'Notes');

    expect(
      find.text('Probe note'),
      findsNothing,
      reason: 'the replaced note is gone from the list',
    );
    expect(
      find.text('Coffee at home'),
      findsOneWidget,
      reason:
          'the list still showed what was there before the write, so the reader '
          'had to restart the app to see the sample',
    );
    expect(listedTitles(tester), hasLength(sampleNotes.length));
  });

  testWidgets('loading the sample into an empty notebook updates the list', (
    tester,
  ) async {
    useTallSurface(tester);
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database);
    expect(find.text('No notes yet'), findsOneWidget);

    await openTab(tester, 'Settings');
    await openSettingsPage(tester, 'Advanced / Demo');
    await pressSettingsRow(tester, 'Load sample notes');
    await leaveSettingsPage(tester);
    await openTab(tester, 'Notes');

    expect(
      listedTitles(tester),
      hasLength(sampleNotes.length),
      reason: 'the samples were written behind a list that never heard of them',
    );
    expect(find.text('Coffee at home'), findsOneWidget);
  });

  testWidgets('clearing all data empties the list', (tester) async {
    useTallSurface(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedProbeNote(database);

    await pumpApp(tester, database);
    expect(listedTitles(tester), ['Probe note']);

    await openTab(tester, 'Settings');
    await openSettingsPage(tester, 'Notebook & data');
    final clear = find.widgetWithText(SettingsRow, 'Clear all notes');
    await tester.ensureVisible(clear);
    await tester.tap(clear);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Delete all'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await leaveSettingsPage(tester);

    await openTab(tester, 'Notes');

    expect(
      find.text('Probe note'),
      findsNothing,
      reason:
          'the deleted note is still on the list, which is the same staleness',
    );
    expect(find.text('No notes yet'), findsOneWidget);
    expect(listedTitles(tester), isEmpty);
  });

  testWidgets('an import that adds a note updates the list', (tester) async {
    useTallSurface(tester);
    final database = createTestDatabase();
    addTearDown(database.close);

    final files = FakeNotebookFileStore(
      read: FileChosen(
        name: 'restore.synapse.md',
        contents: writeNotebookExport(
          NotebookExport(
            exportedAt: DateTime.utc(2026, 2, 1),
            notes: [
              PortableNote(
                id: 'imported',
                title: 'Imported note',
                body: 'Brought back from a file.',
                updatedAt: DateTime.utc(2026, 1, 4),
              ),
            ],
          ),
        ),
      ),
    );

    await pumpApp(tester, database, fileStore: files);
    expect(find.text('No notes yet'), findsOneWidget);

    await openTab(tester, 'Settings');
    await openSettingsPage(tester, 'Notebook & data');
    await pressSettingsRow(tester, 'Choose a file to import');

    final confirm = find.widgetWithText(FilledButton, 'Import 1 note');
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await leaveSettingsPage(tester);

    await openTab(tester, 'Notes');

    expect(
      find.text('Imported note'),
      findsOneWidget,
      reason: 'the imported note was written but the list never reloaded',
    );
  });
}
