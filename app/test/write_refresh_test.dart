library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/sample_notes.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/domain/attachment_picker.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/notebook_file_store.dart';
import 'package:synapse_app/presentation/notebook/note_attachments.dart';
import 'package:synapse_core/synapse_core.dart';

import 'note_editor_toolbar_test.dart' show focusAndRaiseKeyboard, toolbarKey;
import 'support/fake_image_picker.dart';
import 'support/file_store_fake.dart';
import 'support/image_bytes.dart';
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

Future<void> pressSettingsControl(WidgetTester tester, String label) async {
  final control = find.widgetWithText(OutlinedButton, label);
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 200));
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
    await pressSettingsControl(tester, 'Replace with sample notes');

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
    await pressSettingsControl(tester, 'Load sample notes');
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
    final clear = find.widgetWithText(OutlinedButton, 'Clear all notes');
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
    await pressSettingsControl(tester, 'Choose a file to import');

    final confirm = find.widgetWithText(FilledButton, 'Import 1 note');
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    await openTab(tester, 'Notes');

    expect(
      find.text('Imported note'),
      findsOneWidget,
      reason: 'the imported note was written but the list never reloaded',
    );
  });

  testWidgets('deleting an attachment removes it from the note', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final picker = FakeImagePicker(ImagePickResult.picked(tinyPng()));

    await seedProbeNote(database);
    await pumpApp(
      tester,
      database,
      initialLocation: '/notes/probe',
      imagePicker: picker,
    );

    addTearDown(tester.view.reset);
    await focusAndRaiseKeyboard(tester);
    final addImage = toolbarKey('Image');
    await tester.ensureVisible(addImage);
    await tester.tap(addImage);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(AttachmentThumbnail), findsOneWidget);

    final remove = find.textContaining('Remove image');
    await tester.ensureVisible(remove);
    await tester.tap(remove);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      find.byType(AttachmentThumbnail),
      findsNothing,
      reason:
          'the deleted image is still on the note, which is the same staleness '
          'one screen along',
    );
    expect(find.text('No images on this note yet.'), findsNothing);
  });
}
