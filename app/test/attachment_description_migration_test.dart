library;

import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' show Database;
import 'package:synapse_app/data/app_database.dart';

import 'drift/schema.dart';

const String _note = 'espresso';

const String _v4Description = 'The machine, with the new portafilter';

void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  void seedVersionFour(Database raw) {
    raw.execute(
      'INSERT INTO notes (id, title, body, updated_at, created_at, revision) '
      'VALUES (?, ?, ?, ?, ?, ?)',
      [
        _note,
        'Espresso',
        'The espresso machine needs a descaler.',
        1000,
        1000,
        1,
      ],
    );
    raw.execute(
      'INSERT INTO chunks '
      '(id, note_id, chunk_index, content, start_offset, end_offset, '
      'content_hash) VALUES (?, ?, ?, ?, ?, ?, ?)',
      [
        '$_note#0',
        _note,
        0,
        'The espresso machine needs a descaler.',
        0,
        'The espresso machine needs a descaler.'.length,
        'hash-$_note',
      ],
    );
    raw.execute(
      'INSERT INTO chunk_fts (content, note_id, rowid) VALUES (?, ?, ?)',
      ['The espresso machine needs a descaler.', _note, 1],
    );
    raw.execute('INSERT INTO tags (id, name) VALUES (?, ?)', [
      'tag-$_note',
      'kitchen',
    ]);
    raw.execute('INSERT INTO note_tags (note_id, tag_id) VALUES (?, ?)', [
      _note,
      'tag-$_note',
    ]);

    raw.execute(
      'INSERT INTO attachments '
      '(id, note_id, description, mime_type, bytes, byte_length, created_at) '
      'VALUES (?, ?, ?, ?, ?, ?, ?)',
      [
        'image-described',
        _note,
        _v4Description,
        'image/png',
        [137, 80, 78, 71],
        4,
        2000,
      ],
    );
    raw.execute(
      'INSERT INTO attachments '
      '(id, note_id, description, mime_type, bytes, byte_length, created_at) '
      'VALUES (?, ?, ?, ?, ?, ?, ?)',
      [
        'image-plain',
        _note,
        null,
        'image/jpeg',
        [255, 216, 255],
        3,
        2000,
      ],
    );
  }

  test(
    'a version 4 database upgrades with every image and no description',
    () async {
      final schema = await verifier.schemaAt(4);

      final version = schema.rawDatabase.select('PRAGMA user_version');
      expect(version.single['user_version'], 4);

      expect(
        schema.rawDatabase
            .select('PRAGMA table_info(attachments)')
            .map((row) => row['name'] as String),
        contains('description'),
      );

      seedVersionFour(schema.rawDatabase);
      final describedBefore = schema.rawDatabase.select(
        'SELECT id, description FROM attachments ORDER BY rowid',
      );
      expect(describedBefore.first['description'], _v4Description);
      expect(describedBefore.last['description'], isNull);

      final database = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(
        database,

        database.schemaVersion,
        options: const ValidationOptions(validateDropped: true),
      );

      final attachments = await database.attachmentsFor(_note);
      expect(attachments, hasLength(2));

      expect(attachments.map((row) => row.id), [
        'image-described',
        'image-plain',
      ]);
      for (final (id, mimeType, bytes, length) in const [
        ('image-described', 'image/png', [137, 80, 78, 71], 4),
        ('image-plain', 'image/jpeg', [255, 216, 255], 3),
      ]) {
        final row = attachments.firstWhere((candidate) => candidate.id == id);
        expect(row.noteId, _note);
        expect(row.mimeType, mimeType);
        expect(row.bytes, bytes);
        expect(row.byteLength, length);
      }
      expect(await database.attachmentCount(), 2);

      expect((await database.noteById(_note))!.body, contains('descaler'));
      expect((await database.tagsForNote(_note)).map((tag) => tag.name), [
        'kitchen',
      ]);
      expect(
        (await database.searchKeyword('descaler', 20)).single.noteId,
        _note,
      );

      final columns = await database
          .customSelect('PRAGMA table_info(attachments)')
          .get();
      expect([
        for (final row in columns) row.read<String>('name'),
      ], isNot(contains('description')));

      await database.close();
    },
  );

  test('a version 1 file reaches today through the whole chain', () async {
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

    expect(notes.single.paper, isNull);

    final columns = await database
        .customSelect('PRAGMA table_info(attachments)')
        .get();
    final names = [for (final row in columns) row.read<String>('name')];
    expect(names, contains('bytes'));
    expect(names, isNot(contains('description')));

    await database.close();
  });
}
