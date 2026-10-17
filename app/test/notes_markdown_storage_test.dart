library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_core/synapse_core.dart';

import 'support/test_harness.dart';

const markdownBody = r'''
# Shopping

- milk
- *eggs*
- **bread**

The list above is a plan, not a *rendering*.

Use \* to escape a marker, and `*` to quote one.
''';

void main() {
  late DriftNoteRepository repository;

  setUp(() {
    final database = createTestDatabase();
    addTearDown(database.close);
    repository = DriftNoteRepository(
      database: database,
      embeddingProviderId: LocalHashEmbeddingProvider().providerId,
    );
  });

  test('a saved body with markup reads back character for character', () async {
    final note = Note(
      id: 'shopping',
      title: 'Shopping',
      body: markdownBody,
      updatedAt: DateTime(2026, 10, 3),
      createdAt: DateTime(2026, 10, 3),
    );

    final saved = await repository.saveNote(note);
    expect(
      saved.isOk,
      isTrue,
      reason: 'the save must succeed before it counts',
    );

    final loaded = (await repository.getNote('shopping')).valueOrNull;
    expect(loaded, isNotNull);
    expect(
      loaded!.body,
      markdownBody,
      reason:
          'the stored body is not the text that was typed. A rendered view has '
          'reached the body column, so chunking, embedding and search are all '
          'indexing something the user never wrote.',
    );

    expect(loaded.body, startsWith('# Shopping'));
    expect(loaded.body, contains('- *eggs*'));
    expect(loaded.body, contains('**bread**'));
    expect(loaded.body, contains(r'\* to escape'));
    expect(loaded.body, contains('`*` to quote'));
  });

  test('the rendered view of that body is not what storage holds', () async {
    final blocks = const MarkdownParser().parse(markdownBody);
    final flattened = blocks
        .map(
          (block) => switch (block) {
            MarkdownHeading(:final spans) => spans,
            MarkdownParagraph(:final spans) => spans,
            MarkdownListItem(:final spans) => spans,
            MarkdownChecklistItem(:final spans) => spans,
            MarkdownCodeBlock(:final code) => [InlineMarkdownSpan(code)],
            MarkdownImage(:final alt) => [InlineMarkdownSpan(alt)],
          },
        )
        .expand((spans) => spans)
        .map((span) => span.text)
        .join('\n');

    expect(
      flattened,
      isNot(markdownBody),
      reason: 'the test body must contain markup, or it proves nothing',
    );
    expect(flattened, isNot(contains('**bread**')));
    expect(flattened, contains('bread'));
  });

  test('search hits the typed text, markers and all', () async {
    await repository.saveNote(
      Note(
        id: 'shopping',
        title: 'Shopping',
        body: markdownBody,
        updatedAt: DateTime(2026, 10, 3),
        createdAt: DateTime(2026, 10, 3),
      ),
    );

    final hits = (await repository.searchKeyword('Shopping')).valueOrNull;

    expect(hits, isNotEmpty, reason: 'the note must still be findable');
    final hit = hits!.firstWhere((passage) => passage.noteId == 'shopping');
    expect(
      hit.text,
      contains('# Shopping'),
      reason:
          'the indexed passage has lost the heading marker, so the index holds '
          'rendered text rather than the note',
    );
    final body = markdownBody;
    expect(
      body.substring(hit.start, hit.end),
      hit.text,
      reason:
          'the hit must still map back into the source at its own offsets; a '
          'rendered index would put the offsets in a string that does not exist',
    );
  });

  test('the note list is unaffected: a preview is the stored text', () async {
    await repository.saveNote(
      Note(
        id: 'shopping',
        title: '',
        body: markdownBody,
        updatedAt: DateTime(2026, 10, 3),
        createdAt: DateTime(2026, 10, 3),
      ),
    );

    final notes = (await repository.listNotes()).valueOrNull;
    expect(notes, isNotNull);
    final note = notes!.singleWhere((candidate) => candidate.id == 'shopping');

    expect(note.displayTitle, '# Shopping');
    expect(note.preview, contains('- *eggs*'));
    expect(note.preview, contains('**bread**'));
  });
}
