library;

import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' show Database;
import 'package:synapse_app/data/app_database.dart';

import 'drift/schema.dart';

const String _v3Notebook = 'work-notebook';

const List<(String, String, String, int)> _v3Notes = [
  ('espresso', 'Espresso', 'The espresso machine needs a descaler.', 1000),
  ('garden', 'Garden', 'The tomatoes need watering twice a week.', 2000),
];

void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  void seedVersionThree(Database raw) {
    raw.execute(
      'INSERT INTO notebooks (id, name, updated_at) VALUES (?, ?, ?)',
      [_v3Notebook, 'Work', 900],
    );
    for (final (id, title, body, at) in _v3Notes) {
      raw.execute(
        'INSERT INTO notes '
        '(id, title, body, updated_at, created_at, revision, notebook_id) '
        'VALUES (?, ?, ?, ?, ?, ?, ?)',
        [id, title, body, at, at, 1, _v3Notebook],
      );
      raw.execute(
        'INSERT INTO chunks '
        '(id, note_id, chunk_index, content, start_offset, end_offset, '
        'content_hash) VALUES (?, ?, ?, ?, ?, ?, ?)',
        ['$id#0', id, 0, body, 0, body.length, 'hash-$id'],
      );
      raw.execute(
        'INSERT INTO chunk_fts (content, note_id, rowid) VALUES (?, ?, ?)',
        [body, id, id == 'espresso' ? 1 : 2],
      );

      raw.execute('INSERT INTO tags (id, name) VALUES (?, ?)', [
        'tag-$id',
        'kitchen-$id',
      ]);
      raw.execute('INSERT INTO note_tags (note_id, tag_id) VALUES (?, ?)', [
        id,
        'tag-$id',
      ]);

      raw.execute(
        'INSERT INTO attachments '
        '(id, note_id, description, mime_type, bytes, byte_length, created_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?)',
        [
          'image-$id',
          id,
          null,
          'image/png',
          [137, 80, 78, 71],
          4,
          at,
        ],
      );
    }
  }

  test('a version 3 database upgrades with every note and no folder', () async {
    final schema = await verifier.schemaAt(3);

    final version = schema.rawDatabase.select('PRAGMA user_version');
    expect(version.single['user_version'], 3);

    final before = schema.rawDatabase.select(
      "SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name",
    );
    final beforeTables = [for (final row in before) row['name'] as String];
    expect(beforeTables, contains('notebooks'));
    expect(
      schema.rawDatabase
          .select('PRAGMA table_info(notes)')
          .map((row) => row['name'] as String),
      contains('notebook_id'),
    );

    seedVersionThree(schema.rawDatabase);
    final filedBefore = schema.rawDatabase.select(
      'SELECT id, notebook_id FROM notes ORDER BY id',
    );
    expect(
      filedBefore.map((row) => row['notebook_id']),
      everyElement(_v3Notebook),
    );

    final database = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(
      database,

      database.schemaVersion,
      options: const ValidationOptions(validateDropped: true),
    );

    final notes = await database.allNotes();
    expect(notes, hasLength(_v3Notes.length));
    for (final (id, title, body, at) in _v3Notes) {
      final note = notes.firstWhere((candidate) => candidate.id == id);
      expect(note.title, title);
      expect(note.body, body);
      expect(note.createdAt, at);
      expect(note.updatedAt, at);
    }

    final after = await database
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name",
        )
        .get();
    final afterTables = [for (final row in after) row.read<String>('name')];
    expect(afterTables, isNot(contains('notebooks')));
    final columns = await database
        .customSelect('PRAGMA table_info(notes)')
        .get();
    expect([
      for (final row in columns) row.read<String>('name'),
    ], isNot(contains('notebook_id')));

    await database.close();
  });

  test(
    'and it kept the tags, the chunks, the search rows and the images',
    () async {
      final schema = await verifier.schemaAt(3);
      seedVersionThree(schema.rawDatabase);

      final database = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(database, database.schemaVersion);

      final tags = await database.tagsForNote('espresso');
      expect(tags.map((tag) => tag.name), ['kitchen-espresso']);

      final hits = await database.searchKeyword('descaler', 20);
      expect(hits, hasLength(1));
      expect(hits.single.noteId, 'espresso');
      expect(hits.single.start, 0);
      expect(hits.single.end, 'The espresso machine needs a descaler.'.length);

      expect(await database.attachmentCount(), _v3Notes.length);
      final image = await database.attachmentById('image-espresso');
      expect(image, isNotNull);
      expect(image!.noteId, 'espresso');
      expect(image.byteLength, 4);
      expect(image.bytes, [137, 80, 78, 71]);

      await database.close();
    },
  );

  test('a version 1 file reaches version 4 through the whole chain', () async {
    final schema = await verifier.schemaAt(1);
    schema.rawDatabase.execute(
      'INSERT INTO notes (id, title, body, updated_at, created_at, revision) '
      'VALUES (?, ?, ?, ?, ?, ?)',
      ['old-note', 'Old', 'A note from the very first schema.', 500, 500, 1],
    );

    final database = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(
      database,

      database.schemaVersion,
      options: const ValidationOptions(validateDropped: true),
    );

    final notes = await database.allNotes();
    expect(notes.map((note) => note.id), ['old-note']);
    expect(notes.single.body, 'A note from the very first schema.');

    final tables = await database
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
        .get();
    expect([
      for (final row in tables) row.read<String>('name'),
    ], isNot(contains('notebooks')));

    await database.close();
  });
}
