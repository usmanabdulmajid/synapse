library;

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

  void seedVersionOne(Database raw) {
    raw.execute(
      'INSERT INTO notes (id, title, body, updated_at, created_at, revision) '
      'VALUES (?, ?, ?, ?, ?, ?)',
      ['old-note', 'Old note', oldBody, 1000, 1000, 1],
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
  }

  List<List<Object?>> readChunks(Database raw) {
    final rows = raw.select(
      'SELECT id, content, start_offset, end_offset FROM chunks '
      'ORDER BY chunk_index',
    );
    return [
      for (final row in rows)
        [row['id'], row['content'], row['start_offset'], row['end_offset']],
    ];
  }

  (String, int, int) searchVersionOne(Database raw) {
    final rows = raw.select(
      'SELECT c.content AS text, c.start_offset AS s, c.end_offset AS e '
      'FROM chunk_fts JOIN chunks c ON c.rowid = chunk_fts.rowid '
      'WHERE chunk_fts MATCH ?',
      [oldKeyword],
    );
    expect(rows, hasLength(1), reason: 'the old index must find the old note');
    final row = rows.single;
    return (row['text']! as String, row['s']! as int, row['e']! as int);
  }

  test(
    'a version 1 notebook opens after the migration with its notes intact',
    () async {
      final schema = await verifier.schemaAt(1);

      final version = schema.rawDatabase.select('PRAGMA user_version');
      expect(version.single['user_version'], 1);

      final before = schema.rawDatabase.select(
        "SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name",
      );
      final beforeTables = [for (final row in before) row['name'] as String];
      expect(beforeTables, containsAll(['notes', 'chunks', 'chunk_fts']));
      expect(beforeTables, isNot(contains('notebooks')));

      seedVersionOne(schema.rawDatabase);

      final beforeHit = searchVersionOne(schema.rawDatabase);
      final beforeChunks = readChunks(schema.rawDatabase);

      final database = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(database, database.schemaVersion);

      final notes = await database.allNotes();
      expect(notes, hasLength(1));
      expect(notes.single.id, 'old-note');
      expect(notes.single.title, 'Old note');
      expect(notes.single.body, oldBody);

      expect(notes.single.paper, isNull);

      expect(readChunks(schema.rawDatabase), beforeChunks);

      final hits = await database.searchKeyword(oldKeyword, 20);
      expect(hits, hasLength(1));
      expect(hits.single.noteId, 'old-note');
      expect(hits.single.text, beforeHit.$1);
      expect(hits.single.start, beforeHit.$2);
      expect(hits.single.end, beforeHit.$3);

      await database.setNoteTags('old-note', ['tea']);
      final tags = await database.tagsForNote('old-note');
      expect(tags.map((t) => t.name), ['tea']);
      expect(await database.searchKeyword(oldKeyword, 20), hasLength(1));

      await database.close();
    },
  );

  test('the migration creates the new tables and drops none of them', () async {
    final schema = await verifier.schemaAt(1);
    seedVersionOne(schema.rawDatabase);

    final database = AppDatabase(schema.newConnection());

    await verifier.migrateAndValidate(database, database.schemaVersion);

    final tables = await database
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name",
        )
        .get();
    final names = [for (final row in tables) row.read<String>('name')];

    expect(names, containsAll(['notes', 'chunks', 'embedding_cache']));
    expect(names, containsAll(['tags', 'note_tags', 'attachments']));
    expect(names, contains('chunk_fts'));
    expect(names, isNot(contains('notebooks')));

    final rows = await database
        .customSelect("SELECT body FROM notes WHERE id = 'old-note'")
        .get();
    expect(rows, hasLength(1));
    expect(rows.single.read<String>('body'), oldBody);

    await database.close();
  });
}
