library;

import 'dart:typed_data';

import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' show Database;
import 'package:synapse_app/data/app_database.dart';

import 'drift/schema.dart';

const String oldBody =
    'The descaler lives in the cupboard under the sink. '
    'The kettle boils at one hundred degrees. '
    'The espresso machine is descaled every second month.';

const List<(String, int, int, String)> oldChunks = [
  ('old-note#0', 0, 51, 'The descaler lives in the cupboard under the sink.'),
  (
    'old-note#1',
    52,
    oldBody.length,
    'The kettle boils at one hundred degrees. '
        'The espresso machine is descaled every second month.',
  ),
];

const String oldKeyword = 'descaler';

void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  void seedVersionTwo(Database raw) {
    raw.execute(
      'INSERT INTO notes '
      '(id, title, body, updated_at, created_at, revision, notebook_id) '
      'VALUES (?, ?, ?, ?, ?, ?, ?)',
      ['old-note', 'Old note', oldBody, 1000, 1000, 1, 'old-notebook'],
    );
    for (final (index, chunk) in oldChunks.indexed) {
      final (id, start, end, content) = chunk;
      raw.execute(
        'INSERT INTO chunks '
        '(id, note_id, chunk_index, content, start_offset, end_offset, '
        'content_hash) VALUES (?, ?, ?, ?, ?, ?, ?)',
        [id, 'old-note', index, content, start, end, 'hash-$id'],
      );
      raw.execute(
        'INSERT INTO chunk_fts (content, note_id, rowid) VALUES (?, ?, ?)',
        [content, 'old-note', index + 1],
      );
    }
    raw.execute(
      'INSERT INTO notebooks (id, name, updated_at) VALUES (?, ?, ?)',
      ['old-notebook', 'Kitchen', 1000],
    );
    raw.execute('INSERT INTO tags (id, name) VALUES (?, ?)', ['t1', 'tea']);
    raw.execute('INSERT INTO note_tags (note_id, tag_id) VALUES (?, ?)', [
      'old-note',
      't1',
    ]);
  }

  int versionOf(Database raw) =>
      raw.select('PRAGMA user_version').single['user_version']! as int;

  List<String> tablesOf(Database raw) => [
    for (final row in raw.select(
      "SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name",
    ))
      row['name']! as String,
  ];

  test(
    'a version 2 library opens after the migration with its notes intact',
    () async {
      final schema = await verifier.schemaAt(2);

      expect(versionOf(schema.rawDatabase), 2);

      final beforeTables = tablesOf(schema.rawDatabase);
      expect(
        beforeTables,
        containsAll([
          'notes',
          'chunks',
          'chunk_fts',
          'notebooks',
          'tags',
          'note_tags',
        ]),
      );
      expect(
        beforeTables,
        isNot(contains('attachments')),
        reason: 'the fixture must predate the table this ticket adds',
      );

      seedVersionTwo(schema.rawDatabase);

      final database = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(
        database,

        database.schemaVersion,
        options: const ValidationOptions(validateDropped: true),
      );

      expect(tablesOf(schema.rawDatabase), contains('attachments'));
      expect(
        await database.attachmentsFor('old-note'),
        isEmpty,
        reason: 'a migrated note has no attachments, and none were fabricated',
      );

      final notes = await database.allNotes();
      expect(notes, hasLength(1));
      expect(notes.single.id, 'old-note');
      expect(notes.single.title, 'Old note');
      expect(notes.single.body, oldBody);

      expect(tablesOf(schema.rawDatabase), isNot(contains('notebooks')));
      final columns = schema.rawDatabase.select('PRAGMA table_info(notes)');
      expect([
        for (final row in columns) row['name'] as String,
      ], isNot(contains('notebook_id')));

      final hits = await database.searchKeyword(oldKeyword, 20);
      expect(hits, hasLength(1));
      expect(hits.single.noteId, 'old-note');
      expect(hits.single.start, oldChunks.first.$2);
      expect(hits.single.end, oldChunks.first.$3);

      expect((await database.tagsForNote('old-note')).map((t) => t.name), [
        'tea',
      ]);

      await database.insertAttachment(
        AttachmentsCompanion.insert(
          id: 'new-attachment',
          noteId: 'old-note',
          mimeType: 'image/png',
          bytes: Uint8List.fromList(const [1, 2, 3, 4]),
          byteLength: 4,
          createdAt: 2000,
        ),
      );
      expect(await database.attachmentsFor('old-note'), hasLength(1));

      await database.close();
    },
  );

  test(
    'a migrated version 2 database is writable through today\'s schema',
    () async {
      final schema = await verifier.schemaAt(2);
      seedVersionTwo(schema.rawDatabase);

      final database = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(
        database,

        database.schemaVersion,
        options: const ValidationOptions(validateDropped: true),
      );

      await database.setNoteTags('old-note', ['espresso']);
      expect((await database.tagsForNote('old-note')).map((t) => t.name), [
        'espresso',
      ]);

      await database.insertAttachment(
        AttachmentsCompanion.insert(
          id: 'written-after-upgrade',
          noteId: 'old-note',
          mimeType: 'image/png',
          bytes: Uint8List.fromList(const [9, 9, 9]),
          byteLength: 3,
          createdAt: 3000,
        ),
      );
      expect(await database.attachmentsFor('old-note'), hasLength(1));

      final saved = await database.saveNoteWithChunks(
        NotesCompanion.insert(
          id: 'old-note',
          body: 'A second edit, after the upgrade.',
          updatedAt: 4000,
          createdAt: 1000,
        ),
        const [],
      );
      expect(saved, isEmpty);
      expect(
        (await database.noteById('old-note'))!.body,
        'A second edit, after the upgrade.',
      );

      await database.close();
    },
  );

  test('a version 1 library still reaches today through every step', () async {
    final schema = await verifier.schemaAt(1);
    expect(versionOf(schema.rawDatabase), 1);

    schema.rawDatabase.execute(
      'INSERT INTO notes (id, title, body, updated_at, created_at, revision) '
      'VALUES (?, ?, ?, ?, ?, ?)',
      ['v1-note', 'Version one note', oldBody, 1000, 1000, 1],
    );

    final database = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(
      database,

      database.schemaVersion,
      options: const ValidationOptions(validateDropped: true),
    );

    final note = await database.noteById('v1-note');
    expect(note, isNotNull);
    expect(note!.body, oldBody);
    expect(tablesOf(schema.rawDatabase), contains('attachments'));
    expect(tablesOf(schema.rawDatabase), isNot(contains('notebooks')));

    await database.close();
  });
}
