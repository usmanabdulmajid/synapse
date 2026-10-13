library;

import 'package:synapse_core/synapse_core.dart';
import 'package:test/test.dart';

PortableNote note(
  String id, {
  String title = '',
  String? body,
  List<String> tags = const <String>[],
  String? notebookId,
  int images = 0,
  DateTime? createdAt,
  DateTime? updatedAt,
}) => PortableNote(
  id: id,
  title: title,
  body: body ?? 'Body of $id.',
  tags: tags,
  notebookId: notebookId,
  createdAt: createdAt,
  updatedAt: updatedAt ?? DateTime.utc(2026, 1, 1),
  images: [
    for (var i = 0; i < images; i++)
      PortableImage(id: '$id-img-$i', mimeType: 'image/png', byteLength: 1024),
  ],
);

NotebookImportPlan plan(
  List<PortableNote> incoming,
  List<PortableNote> local, {
  List<PortableNotebook> notebooks = const <PortableNotebook>[],
}) => planNotebookImport(
  from: NotebookExport(notes: incoming, notebooks: notebooks),
  into: local,
);

void main() {
  group('what the plan says', () {
    test('a note that is not there yet is added', () {
      final planned = plan([note('n-1')], const []);

      expect(planned.notes.single.status, ImportNoteStatus.added);
      expect(planned.added, 1);
      expect(planned.conflicts, 0);
      expect(planned.unchanged, 0);
      expect(planned.resolve(const {}).map((n) => n.id), ['n-1']);
    });

    test('a note that is already identical is left alone', () {
      final same = note('n-1', title: 'T', body: 'B', tags: const ['tea']);
      final planned = plan([same], [same]);

      expect(planned.notes.single.status, ImportNoteStatus.unchanged);
      expect(planned.unchanged, 1);
      expect(
        planned.resolve(const {}),
        isEmpty,
        reason: 'an unchanged note is not rewritten',
      );
    });

    test('a note that exists and differs is a conflict, not an update', () {
      final planned = plan(
        [note('n-1', body: 'The imported text.')],
        [note('n-1', body: 'The text already here.')],
      );

      expect(planned.notes.single.status, ImportNoteStatus.conflict);
      expect(planned.conflicts, 1);
      expect(planned.added, 0);
      expect(
        planned.notes.single.note.body,
        'The imported text.',
        reason: 'the plan describes the incoming note, so the user can choose',
      );
    });

    test('a tag difference alone is a conflict', () {
      final planned = plan(
        [
          note('n-1', tags: const ['tea', 'oolong']),
        ],
        [
          note('n-1', tags: const ['tea']),
        ],
      );

      expect(planned.notes.single.status, ImportNoteStatus.conflict);
    });

    test('a notebook move alone is a conflict', () {
      final planned = plan(
        [note('n-1', notebookId: 'nb-2')],
        [note('n-1', notebookId: 'nb-1')],
      );

      expect(planned.notes.single.status, ImportNoteStatus.conflict);
    });

    test('a tag written in different case is the same tag', () {
      final planned = plan(
        [
          note('n-1', tags: const ['Tea']),
        ],
        [
          note('n-1', tags: const ['tea']),
        ],
      );

      expect(planned.notes.single.status, ImportNoteStatus.unchanged);
    });

    test('a newer timestamp alone is not a conflict', () {
      final planned = plan(
        [note('n-1', updatedAt: DateTime.utc(2026, 5, 5))],
        [note('n-1', updatedAt: DateTime.utc(2020, 1, 1))],
      );

      expect(planned.notes.single.status, ImportNoteStatus.unchanged);
    });

    test('images the export cannot carry are not a conflict', () {
      final planned = plan([note('n-1', images: 2)], [note('n-1')]);

      expect(planned.notes.single.status, ImportNoteStatus.unchanged);
      expect(planned.imagesNotIncluded, 2);
    });
  });

  group('nothing is overwritten without an explicit choice', () {
    test('a conflict is absent from what would be written by default', () {
      final planned = plan(
        [note('n-1', body: 'incoming'), note('n-2', body: 'new')],
        [note('n-1', body: 'local')],
      );
      final written = planned.resolve(const {});

      expect(written.map((n) => n.id), ['n-2']);
      expect(planned.unresolvedConflicts(const {}).map((n) => n.id), ['n-1']);
    });

    test(
      'a conflict is written when, and only when, the choice says replace',
      () {
        final planned = plan(
          [note('n-1', body: 'incoming'), note('n-2', body: 'incoming two')],
          [note('n-1', body: 'local'), note('n-2', body: 'local two')],
        );
        final written = planned.resolve(const {
          'n-1': ConflictChoice.replaceLocal,
          'n-2': ConflictChoice.keepLocal,
        });

        expect(written.map((n) => n.id), ['n-1']);
        expect(
          planned
              .unresolvedConflicts(const {
                'n-1': ConflictChoice.replaceLocal,
                'n-2': ConflictChoice.keepLocal,
              })
              .map((n) => n.id),
          ['n-2'],
        );
      },
    );

    test('a choice that names nothing changes nothing', () {
      final planned = plan([note('n-1')], const []);
      final written = planned.resolve(const {
        'not-in-this-import': ConflictChoice.replaceLocal,
      });

      expect(written.map((n) => n.id), ['n-1']);
    });
  });

  group('what the plan reports', () {
    test('it carries the fields the file did not have, and the notebooks', () {
      final planned = planNotebookImport(
        from: const NotebookExport(notes: []),
        into: const [],
        missing: const [MissingExportField(field: 'tags', noteId: 'n-1')],
      );

      expect(planned.missing.single.field, 'tags');
      expect(planned.missing.single.noteId, 'n-1');
    });

    test('it names the notebooks the export would create', () {
      final planned = plan(
        [note('n-1', notebookId: 'nb-1')],
        const [],
        notebooks: const [PortableNotebook(id: 'nb-1', name: 'Personal')],
      );

      expect(planned.notebooks.single.name, 'Personal');
    });

    test('a notebook the export names but no note uses is still carried', () {
      final planned = plan(
        const [],
        const [],
        notebooks: const [PortableNotebook(id: 'nb-empty', name: 'Empty')],
      );

      expect(planned.notebooks.single.id, 'nb-empty');
      expect(planned.notes, isEmpty);
    });

    test('the plan preserves the order the manifest listed', () {
      final planned = plan([note('n-3'), note('n-1'), note('n-2')], const []);

      expect(planned.resolve(const {}).map((n) => n.id), ['n-3', 'n-1', 'n-2']);
    });
  });

  group('written out, read back and planned', () {
    test('an export of a notebook adds every note to an empty one', () {
      final written = writeNotebookExport(
        NotebookExport(
          exportedAt: DateTime.utc(2026, 2, 1),
          notebooks: const [PortableNotebook(id: 'nb-1', name: 'Personal')],
          notes: [
            note('n-1', title: 'One', tags: const ['tea'], notebookId: 'nb-1'),
            note('n-2', title: 'Two', images: 1),
          ],
        ),
      );
      final read = readNotebookExport(written) as ReadNotebookExport;
      final planned = planNotebookImport(
        from: read.export,
        into: const [],
        missing: read.missing,
      );

      expect(read.missing, isEmpty);
      expect(planned.added, 2);
      expect(planned.conflicts, 0);
      expect(planned.imagesNotIncluded, 1);
      expect(planned.resolve(const {}).map((n) => n.id), ['n-1', 'n-2']);
    });

    test('importing the same export twice the second time changes nothing', () {
      final exported = NotebookExport(
        notes: [
          note('n-1', title: 'One', body: 'Some text.', tags: const ['tea']),
        ],
      );
      final first =
          readNotebookExport(writeNotebookExport(exported))
              as ReadNotebookExport;

      final second = planNotebookImport(
        from: first.export,
        into: first.export.notes,
      );

      expect(second.notes.single.status, ImportNoteStatus.unchanged);
      expect(second.resolve(const {}), isEmpty);
    });
  });
}
