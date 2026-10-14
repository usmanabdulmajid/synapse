library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/failure.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/library.dart';
import 'package:synapse_app/domain/notebook_file_store.dart';
import 'package:synapse_app/domain/repositories.dart';
import 'package:synapse_core/synapse_core.dart';

import 'support/file_store_fake.dart';
import 'support/test_harness.dart';

Future<void> pumpSettings(
  WidgetTester tester,
  AppDatabase database, {
  FakeNotebookFileStore? files,
  NoteRepository? repository,
}) async {
  tester.view.physicalSize = const Size(800, 3600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await pumpApp(
    tester,
    database,
    initialLocation: '/settings',
    fileStore: files,
    repository: repository,
  );
}

String exportOf(List<PortableNote> notes) => writeNotebookExport(
  NotebookExport(exportedAt: DateTime.utc(2026, 2, 1), notes: notes),
);

Finder exportButton() => find.widgetWithText(OutlinedButton, 'Export notebook');

Finder importButton() =>
    find.widgetWithText(OutlinedButton, 'Choose a file to import');

class _UnreadableNotesRepository implements NoteRepository {
  _UnreadableNotesRepository(this._real);

  final NoteRepository _real;

  @override
  Future<Result<List<Note>>> listNotes() async =>
      const Err(StorageFailure('the notes table could not be read'));

  @override
  Future<Result<List<Notebook>>> listNotebooks() => _real.listNotebooks();

  @override
  Future<Result<List<Chunk>>> pendingChunks({int limit = 64}) =>
      _real.pendingChunks(limit: limit);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late AppDatabase database;

  setUp(() {
    database = createTestDatabase();
    addTearDown(database.close);
  });

  Future<void> seed(AppDatabase database, {required String body}) async {
    final container = createTestContainer(database);
    await repositoryOf(container).saveNote(
      Note(
        id: 'n-1',
        title: 'Tasting notes',
        body: body,
        updatedAt: DateTime.utc(2026, 1, 3),
        createdAt: DateTime.utc(2026, 1, 2),
      ),
    );
  }

  testWidgets('an export writes the notebook and says which file', (
    tester,
  ) async {
    await seed(database, body: 'The 2019 brick is still closed.');
    final files = FakeNotebookFileStore();

    await pumpSettings(tester, database, files: files);

    expect(
      find.textContaining('This would export 1 note'),
      findsOneWidget,
      reason: 'what an export would carry is stated before the button is used',
    );

    await tester.tap(exportButton());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(files.saves, 1);
    expect(
      find.textContaining('Exported 1 note as synapse-notebook-'),
      findsOneWidget,
      reason:
          'the sentence names the file rather than claiming a location: on the '
          'web the browser downloads it, on a device the system sheet takes it, '
          'and the app knows which happened only by the port it was bound to',
    );
    expect(files.writtenContents, contains('The 2019 brick is still closed.'));
  });

  testWidgets('an import states what it would change and changes nothing yet', (
    tester,
  ) async {
    await seed(database, body: 'What I wrote.');
    final files = FakeNotebookFileStore(
      read: FileChosen(
        name: 'restore.synapse.md',
        contents: exportOf([
          PortableNote(
            id: 'n-1',
            title: 'Tasting notes',
            body: 'What they wrote.',
            updatedAt: DateTime.utc(2026, 1, 3),
          ),
          PortableNote(
            id: 'n-2',
            title: 'Brand new',
            body: 'Something new.',
            updatedAt: DateTime.utc(2026, 1, 4),
          ),
        ]),
      ),
    );

    await pumpSettings(tester, database, files: files);
    await tester.tap(importButton());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.textContaining('1 new note would be added'), findsOneWidget);
    expect(find.textContaining('1 note exists and differs'), findsOneWidget);
    expect(
      find.byType(CheckboxListTile),
      findsOneWidget,
      reason: 'the conflicting note is a decision the user makes',
    );

    final container = createTestContainer(database);
    final notes = (await repositoryOf(container).listNotes()).valueOrNull!;
    expect(notes.map((note) => note.id), ['n-1']);
    expect(notes.single.body, 'What I wrote.');
  });

  testWidgets('a conflict is replaced only when its box is ticked', (
    tester,
  ) async {
    await seed(database, body: 'What I wrote.');
    final files = FakeNotebookFileStore(
      read: FileChosen(
        name: 'restore.synapse.md',
        contents: exportOf([
          PortableNote(
            id: 'n-1',
            title: 'Tasting notes',
            body: 'What they wrote.',
            updatedAt: DateTime.utc(2026, 1, 3),
          ),
        ]),
      ),
    );

    await pumpSettings(tester, database, files: files);
    await tester.tap(importButton());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.widgetWithText(FilledButton, 'Import 0 notes'), findsOneWidget);
    final confirm = find.widgetWithText(FilledButton, 'Import 0 notes');
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();

    expect(find.widgetWithText(FilledButton, 'Import 1 note'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Import 1 note'));
    await tester.pump();

    await tester.pump(const Duration(milliseconds: 200));

    final container = createTestContainer(database);
    final note = (await repositoryOf(container).getNote('n-1')).valueOrNull!;
    expect(note.body, 'What they wrote.');
    expect(find.textContaining('Replaced 1 note'), findsOneWidget);
  });

  testWidgets('an import leaves the conflict alone when it is not ticked', (
    tester,
  ) async {
    await seed(database, body: 'What I wrote.');
    final files = FakeNotebookFileStore(
      read: FileChosen(
        name: 'restore.synapse.md',
        contents: exportOf([
          PortableNote(
            id: 'n-1',
            title: 'Tasting notes',
            body: 'What they wrote.',
            updatedAt: DateTime.utc(2026, 1, 3),
          ),
          PortableNote(
            id: 'n-2',
            title: 'Brand new',
            body: 'Something new.',
            updatedAt: DateTime.utc(2026, 1, 4),
          ),
        ]),
      ),
    );

    await pumpSettings(tester, database, files: files);
    await tester.tap(importButton());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.tap(find.widgetWithText(FilledButton, 'Import 1 note'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final container = createTestContainer(database);
    final repository = repositoryOf(container);
    final notes = (await repository.listNotes()).valueOrNull!;
    expect(notes.map((note) => note.id).toSet(), {'n-1', 'n-2'});
    expect(
      notes.firstWhere((note) => note.id == 'n-1').body,
      'What I wrote.',
      reason: 'an unticked conflict is left exactly as the user wrote it',
    );
    expect(
      find.textContaining('1 conflicting note was left as it is'),
      findsOneWidget,
    );
  });

  testWidgets('a file that is not an export is refused with its reason', (
    tester,
  ) async {
    final files = FakeNotebookFileStore(
      read: const FileChosen(name: 'notes.md', contents: '# Just a note\n'),
    );

    await pumpSettings(tester, database, files: files);
    await tester.tap(importButton());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(
      find.textContaining('not a Synapse notebook export'),
      findsOneWidget,
    );
    expect(find.byType(CheckboxListTile), findsNothing);
  });

  testWidgets('a broken read is an error, not a spinner that never ends', (
    tester,
  ) async {
    final container = createTestContainer(database);
    final failing = _UnreadableNotesRepository(repositoryOf(container));

    await pumpSettings(tester, database, repository: failing);

    expect(
      find.textContaining('Could not read your notebook'),
      findsOneWidget,
      reason: 'the failure is decided from hasError before any value is read',
    );
    expect(
      find.textContaining('This would export'),
      findsNothing,
      reason: 'a count that could not be read is not reported as a count',
    );
    expect(exportButton(), findsOneWidget);
  });

  testWidgets('a cancelled save says nothing rather than claiming success', (
    tester,
  ) async {
    final files = FakeNotebookFileStore()..write = const FileWriteCancelled();

    await pumpSettings(tester, database, files: files);
    await tester.tap(exportButton());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(
      find.textContaining('Exported'),
      findsNothing,
      reason: 'nothing was handed over, so nothing may be reported as exported',
    );
    expect(
      find.textContaining('Could not'),
      findsNothing,
      reason: 'a dismissed sheet is the user changing their mind, not an error',
    );
  });

  testWidgets('a sheet that could not be shown is an error with its reason', (
    tester,
  ) async {
    final files = FakeNotebookFileStore()
      ..write = const FileWriteFailed(
        'The export was written inside the app, but this device would not pass '
        'it to another app, so it has not left Synapse.',
      );

    await pumpSettings(tester, database, files: files);
    await tester.tap(exportButton());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(
      find.textContaining('has not left Synapse'),
      findsOneWidget,
      reason: 'a handover that failed is not the same fact as a cancelled one',
    );
  });

  group('ticket 0028: Import asks, and a cancelled ask says nothing', () {
    String exportMatching({required String body}) => exportOf([
      PortableNote(
        id: 'n-1',
        title: 'Tasting notes',
        body: body,
        updatedAt: DateTime.utc(2026, 1, 3),
      ),
    ]);

    testWidgets('pressing Import asks the platform, never the app\'s folder', (
      tester,
    ) async {
      await seed(database, body: 'The 2019 brick is still closed.');
      final files = FakeNotebookFileStore(
        lastExport: FileChosen(
          name: 'the-last-export.synapse.md',
          contents: exportMatching(body: 'The 2019 brick is still closed.'),
        ),
      );

      await pumpSettings(tester, database, files: files);
      await tester.tap(importButton());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(files.opens, 1, reason: 'the button asks the platform for a file');
      expect(
        files.lastExportOpens,
        0,
        reason:
            'the app\'s own export folder is not consulted on the reader\'s '
            'behalf, which is the defect: it answered instantly and no chooser '
            'was ever shown',
      );
      expect(
        find.textContaining('already the same'),
        findsNothing,
        reason: 'nothing was chosen, so nothing may be said about what a file holds',
      );
    });

    testWidgets('a cancelled chooser says nothing at all', (tester) async {
      await seed(database, body: 'The 2019 brick is still closed.');
      final files = FakeNotebookFileStore(
        read: const FileReadCancelled(),
        lastExport: FileChosen(
          name: 'the-last-export.synapse.md',
          contents: exportMatching(body: 'The 2019 brick is still closed.'),
        ),
      );

      await pumpSettings(tester, database, files: files);
      await tester.tap(importButton());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        find.textContaining('already the same'),
        findsNothing,
        reason:
            'the owner\'s report, verbatim, and the sentence this ticket exists '
            'to make impossible',
      );
      expect(
        find.textContaining('Exported'),
        findsNothing,
        reason: 'nothing was chosen, so nothing may be reported as imported',
      );
      expect(
        find.textContaining('Could not'),
        findsNothing,
        reason: 'closing a chooser is the reader changing their mind',
      );
      expect(
        find.byType(CheckboxListTile),
        findsNothing,
        reason: 'a cancelled chooser produces no plan and no decisions',
      );
    });

    testWidgets('the last export is reachable, but only by asking for it', (
      tester,
    ) async {
      await seed(database, body: 'The 2019 brick is still closed.');
      final files = FakeNotebookFileStore(
        read: const FileChosen(
          name: 'from-downloads.synapse.md',
          contents: '# Just a note\n',
        ),
        lastExport: FileChosen(
          name: 'the-last-export.synapse.md',
          contents: exportMatching(body: 'The 2019 brick is still closed.'),
        ),
      );

      await pumpSettings(tester, database, files: files);
      await tester.tap(
        find.widgetWithText(TextButton, 'Import the last export instead'),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(files.lastExportOpens, 1);
      expect(
        files.opens,
        0,
        reason: 'the shortcut does not open the platform\'s chooser',
      );
      expect(find.textContaining('the-last-export.synapse.md'), findsOneWidget);
      expect(find.textContaining('1 note is already the same'), findsWidgets);
    });

    testWidgets('a chosen file whose notes all match names the file it read', (
      tester,
    ) async {
      await seed(database, body: 'The 2019 brick is still closed.');
      final files = FakeNotebookFileStore(
        read: FileChosen(
          name: 'already-mine.synapse.md',
          contents: exportMatching(body: 'The 2019 brick is still closed.'),
        ),
      );

      await pumpSettings(tester, database, files: files);
      await tester.tap(importButton());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        find.textContaining('already-mine.synapse.md'),
        findsOneWidget,
        reason:
            '"already the same" is only sayable about a chosen file, and the '
            'sentence names which one',
      );
      expect(
        find.textContaining('1 note is already the same'),
        findsWidgets,
        reason: 'the chosen file is all-identical, and the screen says so',
      );
    });
  });
}
