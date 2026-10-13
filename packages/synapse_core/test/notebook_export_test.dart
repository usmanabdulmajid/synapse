library;

import 'dart:convert';

import 'package:synapse_core/synapse_core.dart';
import 'package:test/test.dart';

NotebookExport sampleExport() => NotebookExport(
  exportedAt: DateTime.utc(2026, 2, 1, 12),
  notebooks: const [PortableNotebook(id: 'nb-1', name: 'Personal')],
  notes: [
    PortableNote(
      id: 'n-1',
      title: 'Tasting notes',
      body: '# Tasting notes\n\nThe 2019 brick is still closed.\n',
      createdAt: DateTime.utc(2026, 1, 2, 9),
      updatedAt: DateTime.utc(2026, 1, 3, 10),
      tags: const ['tea', 'oolong'],
      notebookId: 'nb-1',
      images: const [
        PortableImage(
          id: 'a-1',
          mimeType: 'image/png',
          byteLength: 18234,
          description: 'whiteboard',
        ),
      ],
      unreadableImages: 1,
    ),
    PortableNote(
      id: 'n-2',
      title: '',
      body: 'No title, and unfiled.\n',
      updatedAt: DateTime.utc(2026, 1, 4, 8),
    ),
  ],
);

const String exportFromAnOlderVersion = '''
<!-- synapse-notebook-export -->
<!-- format: synapse-notebook -->
<!-- format-version: 1 -->
<!-- attachments: not-included -->
<!-- exported-at: 2025-11-02T08:00:00.000Z -->

\`\`\`json
{
  "format": "synapse-notebook",
  "formatVersion": 1,
  "attachments": "not-included",
  "notes": [
    {
      "id": "old-1",
      "title": "Before tags existed",
      "updatedAt": "2025-11-01T07:00:00.000Z"
    }
  ]
}
\`\`\`

\`\`\`markdown
The note that was written before this app had tags or notebooks.
\`\`\`
''';

void main() {
  group('what a reader sees', () {
    test('the file names its own format before any of its content', () {
      final text = writeNotebookExport(sampleExport());
      final lines = text.split('\n');

      expect(lines.first, '<!-- synapse-notebook-export -->');
      expect(text, contains('<!-- format: synapse-notebook -->'));
      expect(text, contains('<!-- format-version: 1 -->'));

      expect(text, contains('<!-- attachments: not-included -->'));
    });

    test("each note's own markdown is in the file verbatim", () {
      final text = writeNotebookExport(sampleExport());

      expect(
        text,
        contains('The 2019 brick is still closed.'),
        reason: 'the note text is the note text, not an escaped copy of it',
      );
      expect(text, contains('No title, and unfiled.'));
    });

    test('the manifest carries tags, notebook and timestamps per note', () {
      final text = writeNotebookExport(sampleExport());
      final manifest = jsonDecode(_manifestJson(text)) as Map<String, Object?>;

      final notes = (manifest['notes']! as List).cast<Map<String, Object?>>();
      expect(notes, hasLength(2));
      expect(notes.first['id'], 'n-1');
      expect(notes.first['title'], 'Tasting notes');
      expect(notes.first['tags'], ['tea', 'oolong']);
      expect(notes.first['notebookId'], 'nb-1');
      expect(notes.first['createdAt'], '2026-01-02T09:00:00.000Z');
      expect(notes.first['updatedAt'], '2026-01-03T10:00:00.000Z');
      expect(notes.first['images'], [
        {
          'id': 'a-1',
          'mimeType': 'image/png',
          'byteLength': 18234,
          'description': 'whiteboard',
        },
      ]);
      expect(notes.first['unreadableImages'], 1);
      expect(manifest['notebooks'], [
        {'id': 'nb-1', 'name': 'Personal'},
      ]);
      expect(manifest['format'], 'synapse-notebook');
      expect(manifest['formatVersion'], 1);
      expect(manifest['attachments'], 'not-included');
    });

    test('the file is text, not a blob: it is valid UTF-8 with no NUL', () {
      final text = writeNotebookExport(sampleExport());
      expect(text.codeUnits.contains(0), isFalse);
      expect(utf8.decode(utf8.encode(text)), text);
    });
  });

  group('the round trip', () {
    test('every note, its text, its tags and its notebook come back', () {
      final written = writeNotebookExport(sampleExport());
      final read = readNotebookExport(written);

      expect(
        read,
        isA<ReadNotebookExport>(),
        reason: 'the file this app writes must be the file this app reads',
      );
      final export = (read as ReadNotebookExport).export;
      expect(read.missing, isEmpty);
      expect(export.exportedAt, DateTime.utc(2026, 2, 1, 12));
      expect(export.notebooks, sampleExport().notebooks);
      expect(export.notes, sampleExport().notes);
    });

    test('a note may contain a fence, and still comes back whole', () {
      const body = 'Before\n\n```dart\nfinal x = 1;\n```\n\nAfter\n';
      final notebook = NotebookExport(
        notes: [
          PortableNote(
            id: 'n-fence',
            title: 'About fences',
            body: body,
            updatedAt: DateTime.utc(2026, 1, 1),
          ),
        ],
      );

      final read = readNotebookExport(writeNotebookExport(notebook));
      expect(read, isA<ReadNotebookExport>());
      expect((read as ReadNotebookExport).export.notes.single.body, body);
    });

    test('an empty body survives as an empty body', () {
      final notebook = NotebookExport(
        notes: [
          PortableNote(
            id: 'n-empty',
            title: 'Blank',
            body: '',
            updatedAt: DateTime.utc(2026, 1, 1),
          ),
        ],
      );

      final read = readNotebookExport(writeNotebookExport(notebook));
      final notes = (read as ReadNotebookExport).export.notes;
      expect(notes.single.body, '');
    });

    test('a notebook with no notes round-trips to no notes', () {
      final notebook = NotebookExport(
        exportedAt: DateTime.utc(2026, 1, 1),
        notes: const [],
      );
      final read = readNotebookExport(writeNotebookExport(notebook));
      expect((read as ReadNotebookExport).export.notes, isEmpty);
    });
  });

  group('reading a file this app did not write', () {
    test('an older export imports, and names every field it did not carry', () {
      final read = readNotebookExport(exportFromAnOlderVersion);

      expect(read, isA<ReadNotebookExport>());
      final readable = read as ReadNotebookExport;
      final note = readable.export.notes.single;
      expect(note.id, 'old-1');
      expect(note.title, 'Before tags existed');
      expect(note.body, contains('before this app had tags'));
      expect(note.updatedAt, DateTime.utc(2025, 11, 1, 7));

      expect(note.tags, isEmpty);
      expect(note.notebookId, isNull);

      expect(readable.missing.map((field) => field.field).toSet(), {
        'createdAt',
        'tags',
        'notebookId',
        'images',
        'unreadableImages',
        'exportedAt',
        'notebooks',
      }, reason: 'a missing field is reported, not silently defaulted');
      for (final field in readable.missing) {
        if (field.field == 'exportedAt' || field.field == 'notebooks') {
          expect(field.noteId, isNull, reason: 'a field of the file itself');
        } else {
          expect(field.noteId, 'old-1');
        }
      }
    });

    test('a file that is not an export is refused with a reason', () {
      final read = readNotebookExport('# Just a note\n\nNothing to see.\n');
      expect(read, isA<UnreadableNotebookExport>());
      expect(
        (read as UnreadableNotebookExport).reason,
        contains('not a Synapse notebook export'),
      );
    });

    test('an export whose manifest and documents disagree is refused', () {
      final whole = writeNotebookExport(sampleExport());

      final truncated = whole.substring(0, whole.lastIndexOf('```markdown'));

      final read = readNotebookExport(truncated);
      expect(read, isA<UnreadableNotebookExport>());
      expect(
        (read as UnreadableNotebookExport).reason,
        contains('2 notes but 1 document'),
      );
    });

    test('a newer format version is refused rather than half-read', () {
      final text = writeNotebookExport(
        sampleExport(),
      ).replaceFirst('"formatVersion": 1', '"formatVersion": 2');

      final read = readNotebookExport(text);
      expect(read, isA<UnreadableNotebookExport>());
      expect(
        (read as UnreadableNotebookExport).reason,
        contains('format version 2'),
      );
    });

    test(
      'an export that carries image bytes is refused, not quietly stripped',
      () {
        final text = writeNotebookExport(sampleExport()).replaceFirst(
          '"attachments": "not-included"',
          '"attachments": "inline"',
        );

        final read = readNotebookExport(text);
        expect(read, isA<UnreadableNotebookExport>());
        expect((read as UnreadableNotebookExport).reason, contains('inline'));
      },
    );

    test('a note with no id is refused: a conflict could not be detected', () {
      final text = writeNotebookExport(
        sampleExport(),
      ).replaceFirst('"id": "n-1",', '');
      final read = readNotebookExport(text);
      expect(read, isA<UnreadableNotebookExport>());
      expect((read as UnreadableNotebookExport).reason, contains('id'));
    });
  });
}

String _manifestJson(String export) {
  final open = export.indexOf('```json\n');
  final close = export.indexOf('\n```', open);
  return export.substring(open + '```json\n'.length, close);
}
