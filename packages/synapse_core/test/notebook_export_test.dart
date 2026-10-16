library;

import 'dart:convert';

import 'package:synapse_core/synapse_core.dart';
import 'package:test/test.dart';

NotebookExport sampleExport() => NotebookExport(
  exportedAt: DateTime.utc(2026, 2, 1, 12),
  notes: [
    PortableNote(
      id: 'n-1',
      title: 'Tasting notes',
      body: '# Tasting notes\n\nThe 2019 brick is still closed.\n',
      createdAt: DateTime.utc(2026, 1, 2, 9),
      updatedAt: DateTime.utc(2026, 1, 3, 10),
      tags: const ['tea', 'oolong'],
      images: const [
        PortableImage(id: 'a-1', mimeType: 'image/png', byteLength: 18234),
      ],
      unreadableImages: 1,
    ),
    PortableNote(
      id: 'n-2',
      title: '',
      body: 'No title.\n',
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

const String exportFromBeforeTheFolderWasRemoved = r"""
<!-- synapse-notebook-export -->
<!-- format: synapse-notebook -->
<!-- format-version: 1 -->
<!-- attachments: not-included -->
<!-- exported-at: 2025-12-24T09:00:00.000Z -->

```json
{
  "format": "synapse-notebook",
  "formatVersion": 1,
  "attachments": "not-included",
  "exportedAt": "2025-12-24T09:00:00.000Z",
  "notebooks": [
    {
      "id": "nb-work",
      "name": "Work"
    }
  ],
  "notes": [
    {
      "id": "filed-1",
      "title": "Filed in Work",
      "createdAt": "2025-12-20T08:00:00.000Z",
      "updatedAt": "2025-12-21T10:30:00.000Z",
      "tags": ["budget"],
      "notebookId": "nb-work",
      "images": [],
      "unreadableImages": 0
    }
  ]
}
```

```markdown
The espresso machine needs a descaler every second month.
```
""";

const String exportFromBeforeTheDescriptionWasRemoved = r"""
<!-- synapse-notebook-export -->
<!-- format: synapse-notebook -->
<!-- format-version: 2 -->
<!-- attachments: not-included -->
<!-- exported-at: 2026-03-02T09:00:00.000Z -->

```json
{
  "format": "synapse-notebook",
  "formatVersion": 2,
  "attachments": "not-included",
  "exportedAt": "2026-03-02T09:00:00.000Z",
  "notes": [
    {
      "id": "described-1",
      "title": "The whiteboard",
      "createdAt": "2026-03-01T08:00:00.000Z",
      "updatedAt": "2026-03-01T10:30:00.000Z",
      "tags": ["studio"],
      "images": [
        {
          "id": "img-whiteboard",
          "mimeType": "image/png",
          "byteLength": 18234,
          "description": "The sprint board, before the retro"
        }
      ],
      "unreadableImages": 0
    }
  ]
}
```

```markdown
The whiteboard photograph is the only record of that retro.
```
""";

void main() {
  group('what a reader sees', () {
    test('the file names its own format before any of its content', () {
      final text = writeNotebookExport(sampleExport());
      final lines = text.split('\n');

      expect(lines.first, '<!-- synapse-notebook-export -->');
      expect(text, contains('<!-- format: synapse-notebook -->'));
      expect(text, contains('<!-- format-version: 3 -->'));

      expect(text, contains('<!-- attachments: not-included -->'));
    });

    test("each note's own markdown is in the file verbatim", () {
      final text = writeNotebookExport(sampleExport());

      expect(
        text,
        contains('The 2019 brick is still closed.'),
        reason: 'the note text is the note text, not an escaped copy of it',
      );
      expect(text, contains('No title.'));
    });

    test(
      'the manifest carries tags and timestamps per note, and no notebook',
      () {
        final text = writeNotebookExport(sampleExport());
        final manifest =
            jsonDecode(_manifestJson(text)) as Map<String, Object?>;

        final notes = (manifest['notes']! as List).cast<Map<String, Object?>>();
        expect(notes, hasLength(2));
        expect(notes.first['id'], 'n-1');
        expect(notes.first['title'], 'Tasting notes');
        expect(notes.first['tags'], ['tea', 'oolong']);
        expect(notes.first['createdAt'], '2026-01-02T09:00:00.000Z');
        expect(notes.first['updatedAt'], '2026-01-03T10:00:00.000Z');
        expect(notes.first['images'], [
          {'id': 'a-1', 'mimeType': 'image/png', 'byteLength': 18234},
        ]);

        final image = ((notes.first['images']! as List).single as Map)
            .cast<String, Object?>();
        expect(image.containsKey('description'), isFalse);
        expect(notes.first['unreadableImages'], 1);

        expect(notes.first.containsKey('notebookId'), isFalse);
        expect(manifest.containsKey('notebooks'), isFalse);
        expect(manifest['format'], 'synapse-notebook');
        expect(manifest['formatVersion'], 3);
        expect(manifest['attachments'], 'not-included');
      },
    );

    test('the file is text, not a blob: it is valid UTF-8 with no NUL', () {
      final text = writeNotebookExport(sampleExport());
      expect(text.codeUnits.contains(0), isFalse);
      expect(utf8.decode(utf8.encode(text)), text);
    });
  });

  group('the round trip', () {
    test('every note, its text and its tags come back', () {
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

      expect(readable.missing.map((field) => field.field).toSet(), {
        'createdAt',
        'tags',
        'images',
        'unreadableImages',
        'exportedAt',
      }, reason: 'a missing field is reported, not silently defaulted');
      for (final field in readable.missing) {
        if (field.field == 'exportedAt') {
          expect(field.noteId, isNull, reason: 'a field of the file itself');
        } else {
          expect(field.noteId, 'old-1');
        }
      }
    });

    test(
      'a version-1 export still imports, with its notes landing unfiled',
      () {
        final read = readNotebookExport(exportFromBeforeTheFolderWasRemoved);

        expect(
          read,
          isA<ReadNotebookExport>(),
          reason:
              'a file written before the folder was removed must still import',
        );
        final readable = read as ReadNotebookExport;

        final note = readable.export.notes.single;
        expect(note.id, 'filed-1');
        expect(note.title, 'Filed in Work');
        expect(
          note.body,
          'The espresso machine needs a descaler every second month.',
        );
        expect(note.tags, ['budget']);
        expect(note.createdAt, DateTime.utc(2025, 12, 20, 8));
        expect(note.updatedAt, DateTime.utc(2025, 12, 21, 10, 30));
        expect(
          readable.missing,
          isEmpty,
          reason: 'every field this version expects is present in the old file',
        );
      },
    );

    test('and it is not refused for the notebook fields it carries', () {
      final withFolders =
          readNotebookExport(exportFromBeforeTheFolderWasRemoved)
              as ReadNotebookExport;
      final without =
          readNotebookExport(
                exportFromBeforeTheFolderWasRemoved
                    .replaceFirst(
                      '  "notebooks": [\n    {\n      "id": "nb-work",\n      "name": "Work"\n    }\n  ],\n',
                      '',
                    )
                    .replaceFirst('      "notebookId": "nb-work",\n', ''),
              )
              as ReadNotebookExport;

      expect(withFolders.export.notes, without.export.notes);
      expect(withFolders.missing, without.missing);
      expect(
        withFolders.export.toString(),
        without.export.toString(),
        reason: 'the folder fields change nothing about what is imported',
      );
    });

    test(
      'a version-2 export still imports, with its images landing undescribed',
      () {
        final read = readNotebookExport(
          exportFromBeforeTheDescriptionWasRemoved,
        );

        expect(
          read,
          isA<ReadNotebookExport>(),
          reason:
              'a file written before the description was removed must still '
              'import',
        );
        final readable = read as ReadNotebookExport;

        final note = readable.export.notes.single;
        expect(note.id, 'described-1');
        expect(note.title, 'The whiteboard');
        expect(
          note.body,
          'The whiteboard photograph is the only record of that retro.',
        );
        expect(note.tags, ['studio']);
        expect(note.images, hasLength(1));
        final image = note.images.single;
        expect(image.id, 'img-whiteboard');
        expect(image.mimeType, 'image/png');
        expect(image.byteLength, 18234);
        expect(
          readable.missing,
          isEmpty,
          reason: 'every field this version expects is present in the old file',
        );
      },
    );

    test('and it is not refused for the description it carries', () {
      final withDescriptions =
          readNotebookExport(exportFromBeforeTheDescriptionWasRemoved)
              as ReadNotebookExport;
      final without =
          readNotebookExport(
                exportFromBeforeTheDescriptionWasRemoved.replaceFirst(
                  ',\n          "description": '
                      '"The sprint board, before the retro"',
                  '',
                ),
              )
              as ReadNotebookExport;

      expect(withDescriptions.export.notes, without.export.notes);
      expect(withDescriptions.missing, without.missing);
      expect(
        withDescriptions.export.toString(),
        without.export.toString(),
        reason: 'the description changes nothing about what is imported',
      );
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
      final newer = notebookExportFormatVersion + 1;
      final text = writeNotebookExport(sampleExport()).replaceFirst(
        '"formatVersion": $notebookExportFormatVersion',
        '"formatVersion": $newer',
      );

      final read = readNotebookExport(text);
      expect(read, isA<UnreadableNotebookExport>());
      final reason = (read as UnreadableNotebookExport).reason;
      expect(reason, contains('format version $newer'));
      expect(
        reason,
        contains('understands version $notebookExportFormatVersion'),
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
