library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/domain/attachment_picker.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/notebook_file_store.dart';
import 'package:synapse_app/domain/notebook_transfer.dart';
import 'package:synapse_app/domain/repositories.dart';
import 'package:synapse_core/synapse_core.dart';

import 'support/file_store_fake.dart';
import 'support/image_bytes.dart';
import 'support/test_harness.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase database;

  setUp(() {
    database = createTestDatabase();
    addTearDown(database.close);
  });

  NotebookTransfer transferOver(
    NoteRepository repository,
    FakeNotebookFileStore files,
  ) => NotebookTransfer(
    repository: repository,
    files: files,
    now: () => DateTime.utc(2026, 2, 1, 12),
  );

  test('an export writes the notes, their tags and their notebook', () async {
    final container = createTestContainer(database);
    final repository = repositoryOf(container);
    final notebookId = (await repository.saveNotebook(name: 'Personal'))
        .valueOrNull!;

    await repository.saveNote(
      Note(
        id: 'n-1',
        title: 'Tasting notes',
        body: 'The 2019 brick is still closed.',
        createdAt: DateTime.utc(2026, 1, 2, 9),
        updatedAt: DateTime.utc(2026, 1, 3, 10),
      ),
    );
    await repository.setTagsOn('n-1', ['tea', 'oolong']);
    await repository.setNotebookOn('n-1', notebookId);
    await repository.saveNote(
      Note(
        id: 'n-2',
        title: '',
        body: 'Unfiled, and has no tags.',
        updatedAt: DateTime.utc(2026, 1, 4, 8),
      ),
    );

    final files = FakeNotebookFileStore();
    final result = await transferOver(repositoryOf(container), files).export();

    expect(result.isOk, isTrue);
    final written = result.valueOrNull;
    expect(written, isA<ExportWritten>());
    expect(files.writtenName, 'synapse-notebook-2026-02-01.synapse.md');

    final read = readNotebookExport(files.writtenContents!);
    expect(read, isA<ReadNotebookExport>());
    final export = (read as ReadNotebookExport).export;
    expect(read.missing, isEmpty);

    final first = export.notes.firstWhere((note) => note.id == 'n-1');
    expect(first.title, 'Tasting notes');
    expect(first.body, 'The 2019 brick is still closed.');
    expect(first.tags, ['oolong', 'tea']);
    expect(first.notebookId, notebookId);
    expect(first.createdAt, DateTime.utc(2026, 1, 2, 9));
    expect(first.updatedAt, DateTime.utc(2026, 1, 3, 10));
    expect(export.notebooks.map((notebook) => notebook.name), ['Personal']);
    expect(
      export.notes.map((note) => note.id),
      containsAll(<String>['n-1', 'n-2']),
    );
  });

  test('an export names the images it does not carry', () async {
    final container = createTestContainer(database);
    final repository = repositoryOf(container);
    await repository.saveNote(
      Note(
        id: 'n-img',
        title: 'Whiteboard',
        body: 'See the photograph.',
        updatedAt: DateTime.utc(2026, 1, 5),
      ),
    );
    await repository.attachImage(
      noteId: 'n-img',
      picked: ImagePickResult.picked(tinyPng()),
      description: 'whiteboard',
    );

    final files = FakeNotebookFileStore();
    final written = (await transferOver(
      repository,
      files,
    ).export()).valueOrNull;

    final read =
        readNotebookExport(files.writtenContents!) as ReadNotebookExport;
    final images = read.export.notes.single.images;
    expect(images.single.mimeType, 'image/png');
    expect(images.single.description, 'whiteboard');
    expect(images.single.byteLength, greaterThan(0));
    expect(written, isA<ExportWritten>());
    expect((written! as ExportWritten).imagesNotIncluded, 1);
  });

  test('a cancelled save writes nothing and is not an error', () async {
    final container = createTestContainer(database);
    final files = FakeNotebookFileStore()..write = const FileWriteCancelled();

    final result = await transferOver(repositoryOf(container), files).export();

    expect(result.isOk, isTrue);
    expect(result.valueOrNull, isA<ExportCancelled>());
  });

  test('a save that fails carries the store\'s own sentence', () async {
    final container = createTestContainer(database);
    final files = FakeNotebookFileStore()
      ..write = const FileWriteFailed('The browser refused the download.');

    final result = await transferOver(repositoryOf(container), files).export();

    expect(result.isErr, isTrue);
    expect(
      result.failureOrNull!.userMessage,
      'The browser refused the download.',
    );
  });

  test('choosing a file plans an import and writes nothing', () async {
    final container = createTestContainer(database);
    final repository = repositoryOf(container);
    await repository.saveNote(
      Note(
        id: 'n-1',
        title: 'Mine',
        body: 'What I wrote.',
        updatedAt: DateTime.utc(2026, 1, 1),
      ),
    );

    final files = FakeNotebookFileStore(
      read: FileChosen(
        name: 'from-my-laptop.synapse.md',
        contents: writeNotebookExport(
          NotebookExport(
            exportedAt: DateTime.utc(2026, 2, 1),
            notes: [
              PortableNote(
                id: 'n-1',
                title: 'Mine',
                body: 'What I wrote.',
                updatedAt: DateTime.utc(2026, 1, 1),
              ),
              PortableNote(
                id: 'n-2',
                title: 'Theirs',
                body: 'Something new.',
                updatedAt: DateTime.utc(2026, 1, 2),
                tags: const ['shared'],
              ),
            ],
          ),
        ),
      ),
    );

    final result = await transferOver(
      repositoryOf(container),
      files,
    ).chooseImport();

    expect(result.isOk, isTrue);
    final choice = result.valueOrNull;
    expect(choice, isA<ImportChosen>());
    final plan = (choice! as ImportChosen).plan;
    expect(plan.added, 1);
    expect(plan.unchanged, 1);
    expect(plan.conflicts, 0);
    expect(files.opens, 1);

    expect((await repository.listNotes()).valueOrNull!.map((note) => note.id), [
      'n-1',
    ]);
  });

  test('a file that is not an export is refused with its reason', () async {
    final container = createTestContainer(database);
    final files = FakeNotebookFileStore(
      read: const FileChosen(name: 'notes.md', contents: '# Just a note\n'),
    );

    final result = await transferOver(
      repositoryOf(container),
      files,
    ).chooseImport();

    expect(result.isErr, isTrue);
    expect(
      result.failureOrNull!.userMessage,
      contains('not a Synapse notebook export'),
    );
  });

  test('an open the user cancelled says so rather than failing', () async {
    final container = createTestContainer(database);
    final files = FakeNotebookFileStore(read: const FileReadCancelled());

    final result = await transferOver(
      repositoryOf(container),
      files,
    ).chooseImport();

    expect(result.isOk, isTrue);
    expect(result.valueOrNull, isA<ImportCancelled>());
  });

  test('an import writes the new notes and leaves a conflict alone', () async {
    final container = createTestContainer(database);
    final repository = repositoryOf(container);
    await repository.saveNote(
      Note(
        id: 'n-1',
        title: 'Mine',
        body: 'What I wrote.',
        updatedAt: DateTime.utc(2026, 1, 1),
      ),
    );
    await repository.setTagsOn('n-1', ['mine']);

    final files = FakeNotebookFileStore(
      read: FileChosen(
        name: 'restore.synapse.md',
        contents: writeNotebookExport(
          NotebookExport(
            exportedAt: DateTime.utc(2026, 2, 1),
            notebooks: const [
              PortableNotebook(id: 'nb-imported', name: 'Imported'),
            ],
            notes: [
              PortableNote(
                id: 'n-1',
                title: 'Theirs',
                body: 'What they wrote.',
                updatedAt: DateTime.utc(2026, 1, 1),
                tags: const ['shared'],
              ),
              PortableNote(
                id: 'n-2',
                title: 'New',
                body: 'Brand new.',
                updatedAt: DateTime.utc(2026, 1, 2),
                tags: const ['shared'],
                notebookId: 'nb-imported',
              ),
            ],
          ),
        ),
      ),
    );

    final transfer = transferOver(repositoryOf(container), files);
    final chosen = (await transfer.chooseImport()).valueOrNull! as ImportChosen;

    final applied = await transfer.applyImport(chosen.plan, const {});

    expect(applied.isOk, isTrue);
    expect(applied.valueOrNull!.added, 1);
    expect(applied.valueOrNull!.replaced, 0);
    expect(applied.valueOrNull!.unchanged, 0);

    final mine = (await repository.getNote('n-1')).valueOrNull!;
    expect(mine.title, 'Mine');
    expect(mine.body, 'What I wrote.');
    expect(
      (await repository.tagsOn('n-1')).valueOrNull!.map((tag) => tag.name),
      ['mine'],
    );

    final theirs = (await repository.getNote('n-2')).valueOrNull!;
    expect(theirs.title, 'New');
    expect(theirs.body, 'Brand new.');
    expect(theirs.notebookId, 'nb-imported');
    expect(
      (await repository.tagsOn('n-2')).valueOrNull!.map((tag) => tag.name),
      ['shared'],
    );

    final notebooks = (await repository.listNotebooks()).valueOrNull!;
    expect(
      notebooks.firstWhere((notebook) => notebook.id == 'nb-imported').name,
      'Imported',
    );
    expect(
      notebooks
          .firstWhere((notebook) => notebook.id == 'nb-imported')
          .noteCount,
      1,
    );
  });

  test('an import replaces the conflict the user chose to replace', () async {
    final container = createTestContainer(database);
    final repository = repositoryOf(container);
    await repository.saveNote(
      Note(
        id: 'n-1',
        title: 'Mine',
        body: 'What I wrote.',
        updatedAt: DateTime.utc(2026, 1, 1),
      ),
    );
    await repository.setTagsOn('n-1', ['mine']);

    final files = FakeNotebookFileStore(
      read: FileChosen(
        name: 'restore.synapse.md',
        contents: writeNotebookExport(
          NotebookExport(
            notes: [
              PortableNote(
                id: 'n-1',
                title: 'Theirs',
                body: 'What they wrote.',
                updatedAt: DateTime.utc(2026, 1, 1),
                tags: const ['shared'],
              ),
            ],
          ),
        ),
      ),
    );

    final transfer = transferOver(repositoryOf(container), files);
    final chosen = (await transfer.chooseImport()).valueOrNull! as ImportChosen;

    final applied = await transfer.applyImport(chosen.plan, const {
      'n-1': ConflictChoice.replaceLocal,
    });

    expect(applied.valueOrNull!.replaced, 1);
    final replaced = (await repository.getNote('n-1')).valueOrNull!;
    expect(replaced.title, 'Theirs');
    expect(replaced.body, 'What they wrote.');
    expect(
      (await repository.tagsOn('n-1')).valueOrNull!.map((tag) => tag.name),
      ['shared'],
    );
  });

  test('a whole notebook survives export into a fresh database', () async {
    final source = createTestContainer(database);
    final from = repositoryOf(source);
    final notebookId = (await from.saveNotebook(name: 'Work')).valueOrNull!;
    await from.saveNote(
      Note(
        id: 'n-1',
        title: 'Standup',
        body: 'Yesterday: export. Today: import.',
        createdAt: DateTime.utc(2026, 1, 2, 9),
        updatedAt: DateTime.utc(2026, 1, 3, 10),
      ),
    );
    await from.setTagsOn('n-1', ['work', 'notes']);
    await from.setNotebookOn('n-1', notebookId);
    await from.saveNote(
      Note(
        id: 'n-2',
        title: '',
        body: 'A note with no title and no notebook.',
        updatedAt: DateTime.utc(2026, 1, 4, 8),
      ),
    );

    final files = FakeNotebookFileStore();
    await transferOver(repositoryOf(source), files).export();

    final targetDatabase = createTestDatabase();
    addTearDown(targetDatabase.close);
    final target = createTestContainer(targetDatabase);
    final restoreFiles = FakeNotebookFileStore(
      read: FileChosen(
        name: 'export.synapse.md',
        contents: files.writtenContents!,
      ),
    );
    final restore = transferOver(repositoryOf(target), restoreFiles);

    final chosen = (await restore.chooseImport()).valueOrNull! as ImportChosen;
    expect(chosen.plan.added, 2);
    final applied = await restore.applyImport(chosen.plan, const {});
    expect(applied.isOk, isTrue);

    final into = repositoryOf(target);
    final notes = (await into.listNotes()).valueOrNull!;
    final standup = notes.firstWhere((note) => note.id == 'n-1');
    expect(standup.title, 'Standup');
    expect(standup.body, 'Yesterday: export. Today: import.');
    expect((await into.tagsOn('n-1')).valueOrNull!.map((tag) => tag.name), [
      'notes',
      'work',
    ]);
    expect(standup.notebookId, notebookId);
    expect(
      (await into.listNotebooks()).valueOrNull!
          .firstWhere((notebook) => notebook.id == notebookId)
          .name,
      'Work',
    );
    final untitled = notes.firstWhere((note) => note.id == 'n-2');
    expect(untitled.title, '');
    expect(untitled.body, 'A note with no title and no notebook.');
    expect(untitled.notebookId, isNull);

    final again = (await restore.chooseImport()).valueOrNull! as ImportChosen;
    expect(again.plan.added, 0);
    expect(again.plan.unchanged, 2);
    final nothing = await restore.applyImport(again.plan, const {});
    expect(nothing.valueOrNull!.unchanged, 2);
    expect(
      (await into.listNotes()).valueOrNull!.map((note) => note.id).toSet(),
      {'n-1', 'n-2'},
    );
  });

  test('an import reports the fields the file did not carry', () async {
    final container = createTestContainer(database);
    const older = '''
<!-- synapse-notebook-export -->
<!-- format: synapse-notebook -->
<!-- format-version: 1 -->
<!-- attachments: not-included -->

```json
{
  "format": "synapse-notebook",
  "formatVersion": 1,
  "attachments": "not-included",
  "notes": [
    {"id": "old-1", "title": "Before tags", "updatedAt": "2025-11-01T07:00:00.000Z"}
  ]
}
```

```markdown
Written before this app had tags or notebooks.
```
''';
    final files = FakeNotebookFileStore(
      read: const FileChosen(name: 'old.synapse.md', contents: older),
    );
    final transfer = transferOver(repositoryOf(container), files);

    final chosen = (await transfer.chooseImport()).valueOrNull! as ImportChosen;
    expect(chosen.plan.added, 1);
    expect(
      chosen.plan.missing.map((field) => field.field),
      containsAll(<String>['tags', 'notebookId', 'createdAt']),
    );

    final applied = await transfer.applyImport(chosen.plan, const {});
    final outcome = applied.valueOrNull!;
    expect(
      outcome.missing.map((field) => field.field),
      containsAll(<String>['tags', 'notebookId']),
      reason: 'what the file did not carry is reported after the import too',
    );
    final note = (await repositoryOf(container).getNote('old-1')).valueOrNull!;
    expect(note.body, contains('before this app had tags'));
    expect(
      (await repositoryOf(container).tagsOn('old-1')).valueOrNull,
      isEmpty,
    );
  });

  group('ticket 0028: choosing a file and reading the last export are two acts', () {
    const alreadyMatching = '''
<!-- synapse-notebook-export -->
<!-- format: synapse-notebook -->
<!-- format-version: 1 -->

```json
{
  "format": "synapse-notebook",
  "formatVersion": 1,
  "notes": [
    {"id": "n-1", "title": "Mine", "updatedAt": "2026-01-01T00:00:00.000Z"}
  ]
}
```

```markdown
What I wrote.
```
''';

    test(
      'choosing reads what the platform handed over, and nothing else',
      () async {
        final container = createTestContainer(database);
        await repositoryOf(container).saveNote(
          Note(
            id: 'n-1',
            title: 'Mine',
            body: 'What I wrote.',
            updatedAt: DateTime.utc(2026, 1, 1),
          ),
        );
        final files = FakeNotebookFileStore(
          read: FileChosen(
            name: 'from-downloads.synapse.md',
            contents: writeNotebookExport(
              NotebookExport(
                exportedAt: DateTime.utc(2026, 2, 1),
                notes: [
                  PortableNote(
                    id: 'n-2',
                    title: 'Theirs',
                    body: 'Something new.',
                    updatedAt: DateTime.utc(2026, 1, 2),
                  ),
                ],
              ),
            ),
          ),
          lastExport: const FileChosen(
            name: 'the-last-export.synapse.md',
            contents: alreadyMatching,
          ),
        );

        final choice = (await transferOver(
          repositoryOf(container),
          files,
        ).chooseImport()).valueOrNull!;

        expect(choice, isA<ImportChosen>());
        expect(
          (choice as ImportChosen).fileName,
          'from-downloads.synapse.md',
          reason: 'the file named is the one the platform handed over',
        );
        expect(choice.plan.added, 1);
        expect(files.opens, 1, reason: 'the platform is asked exactly once');
        expect(
          files.lastExportOpens,
          0,
          reason:
              'the app\'s own folder is not read on the reader\'s behalf; that '
              'silent read is the defect this ticket fixes',
        );
      },
    );

    test(
      'cancelling the chooser imports nothing, even with an export waiting',
      () async {
        final container = createTestContainer(database);

        final files = FakeNotebookFileStore(
          read: const FileReadCancelled(),
          lastExport: const FileChosen(
            name: 'the-last-export.synapse.md',
            contents: alreadyMatching,
          ),
        );

        final result = await transferOver(
          repositoryOf(container),
          files,
        ).chooseImport();

        expect(result.isOk, isTrue);
        expect(
          result.valueOrNull,
          isA<ImportCancelled>(),
          reason: 'cancelling is cancelled; nothing was chosen to import',
        );
        expect(
          files.lastExportOpens,
          0,
          reason:
              'the waiting export is not a fallback for a cancelled chooser',
        );
      },
    );

    test('a chosen file whose notes all match is a plan, named', () async {
      final container = createTestContainer(database);
      await repositoryOf(container).saveNote(
        Note(
          id: 'n-1',
          title: 'Mine',
          body: 'What I wrote.',
          updatedAt: DateTime.utc(2026, 1, 1),
        ),
      );
      final files = FakeNotebookFileStore(
        read: const FileChosen(
          name: 'already-mine.synapse.md',
          contents: alreadyMatching,
        ),
      );

      final choice = (await transferOver(
        repositoryOf(container),
        files,
      ).chooseImport()).valueOrNull!;

      expect(choice, isA<ImportChosen>());
      final chosen = choice as ImportChosen;
      expect(
        chosen.fileName,
        'already-mine.synapse.md',
        reason:
            '"already the same" is only sayable about a file that was actually '
            'chosen, and the sentence names it',
      );
      expect(chosen.plan.unchanged, 1);
      expect(chosen.plan.added, 0);
      expect(chosen.plan.conflicts, 0);
    });

    test(
      'the shortcut reads the app\'s own folder, and is asked for by name',
      () async {
        final container = createTestContainer(database);
        await repositoryOf(container).saveNote(
          Note(
            id: 'n-1',
            title: 'Mine',
            body: 'What I wrote.',
            updatedAt: DateTime.utc(2026, 1, 1),
          ),
        );
        final files = FakeNotebookFileStore(
          read: const FileReadCancelled(),
          lastExport: const FileChosen(
            name: 'the-last-export.synapse.md',
            contents: alreadyMatching,
          ),
        );

        final choice = (await transferOver(
          repositoryOf(container),
          files,
        ).chooseLastExport()).valueOrNull!;

        expect(
          choice,
          isA<ImportChosen>(),
          reason: 'the shortcut is a real option, named by the caller',
        );
        expect((choice as ImportChosen).fileName, 'the-last-export.synapse.md');
        expect(files.lastExportOpens, 1);
        expect(
          files.opens,
          0,
          reason: 'the shortcut does not open a chooser either',
        );
      },
    );
  });
}
