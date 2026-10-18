library;

import 'package:drift/drift.dart' show Value;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' show Database;
import 'package:synapse_app/data/app_database.dart';

import 'drift/schema.dart';

const String _note = 'v5-note';

const String _title = 'A note from before the paper';

const String _passage = 'The descaler lives in the cupboard under the sink.';

const String _body = '$_passage The kettle boils at one hundred degrees.';

void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  void seedVersionFive(Database raw) {
    raw.execute(
      'INSERT INTO notes (id, title, body, updated_at, created_at, revision) '
      'VALUES (?, ?, ?, ?, ?, ?)',
      [_note, _title, _body, 1000, 900, 1],
    );
    raw.execute(
      'INSERT INTO chunks '
      '(id, note_id, chunk_index, content, start_offset, end_offset, '
      'content_hash) VALUES (?, ?, ?, ?, ?, ?, ?)',
      ['$_note#0', _note, 0, _passage, 0, _passage.length, 'hash-$_note-0'],
    );
    raw.execute(
      'INSERT INTO chunk_fts (content, note_id, rowid) VALUES (?, ?, ?)',
      [_passage, _note, 1],
    );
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

  test(
    'a version 5 notebook opens at version 6 with its notes and no paper',
    () async {
      final schema = await verifier.schemaAt(5);

      final version = schema.rawDatabase.select('PRAGMA user_version');
      expect(version.single['user_version'], 5);
      expect(
        schema.rawDatabase
            .select('PRAGMA table_info(notes)')
            .map((row) => row['name'] as String),
        isNot(contains('paper')),
        reason: 'the fixture must predate the column this ticket adds',
      );

      seedVersionFive(schema.rawDatabase);
      final chunksBefore = readChunks(schema.rawDatabase);

      final database = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(
        database,
        database.schemaVersion,
        options: const ValidationOptions(validateDropped: true),
      );

      final note = await database.noteById(_note);
      expect(note, isNotNull);
      expect(note!.id, _note);
      expect(note.title, _title);
      expect(note.body, _body);
      expect(note.updatedAt, 1000);
      expect(note.createdAt, 900);
      expect(note.revision, 1);

      expect(note.paper, isNull);

      expect(readChunks(schema.rawDatabase), chunksBefore);
      final hits = await database.searchKeyword('descaler', 20);
      expect(hits, hasLength(1));
      expect(hits.single.noteId, _note);
      expect(hits.single.text, chunksBefore.single[1]);
      expect(hits.single.start, chunksBefore.single[2]);
      expect(hits.single.end, chunksBefore.single[3]);

      await (database.update(database.notes)..where((t) => t.id.equals(_note)))
          .write(const NotesCompanion(paper: Value('yellow')));
      final chosen = (await database.noteById(_note))!;
      expect(chosen.paper, 'yellow');

      expect(chosen.title, _title);
      expect(chosen.body, _body);
      expect(chosen.updatedAt, 1000);
      expect(chosen.createdAt, 900);
      expect(chosen.revision, 1);

      await database.close();
    },
  );
}
