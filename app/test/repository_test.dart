library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/data/vector_search_service.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_core/synapse_core.dart';

import 'support/test_harness.dart';

String bodyOf(String sentence, int sentences) =>
    List.filled(sentences, sentence).join(' ');

Note noteWith(String id, String body, {DateTime? at, String? paper}) {
  final when = at ?? DateTime(2026, 10, 3, 12);
  return Note(
    id: id,
    title: 'Note $id',
    body: body,
    updatedAt: when,
    createdAt: when,
    paper: paper,
  );
}

void main() {
  late AppDatabase database;
  late DriftNoteRepository repository;

  setUp(() {
    database = createTestDatabase();
    repository = DriftNoteRepository(
      database: database,
      embeddingProviderId: 'test-embedder',
    );
  });

  tearDown(() => database.close());

  group('notes', () {
    test('are listed most recently edited first', () async {
      await repository.saveNote(
        noteWith('a', 'alpha note', at: DateTime(2026, 1, 1)),
      );
      await repository.saveNote(
        noteWith('b', 'bravo note', at: DateTime(2026, 6, 1)),
      );
      await repository.saveNote(
        noteWith('c', 'charlie note', at: DateTime(2026, 3, 1)),
      );

      final notes = (await repository.listNotes()).valueOrNull!;

      expect(notes.map((n) => n.id), ['b', 'c', 'a']);
    });

    test('round-trip through storage unchanged', () async {
      final original = noteWith('a', 'The descaler is in the cupboard.');
      await repository.saveNote(original);

      final loaded = (await repository.getNote('a')).valueOrNull!;

      expect(loaded.id, original.id);
      expect(loaded.title, original.title);
      expect(loaded.body, original.body);
      expect(loaded.updatedAt, original.updatedAt);
    });

    test('a missing note is a failure, not a throw', () async {
      final result = await repository.getNote('does-not-exist');

      expect(result.isErr, isTrue);
    });

    test('are deleted with their chunks', () async {
      await repository.saveNote(
        noteWith('a', bodyOf('Sentence about tea.', 40)),
      );

      final before = await database.allNotes();
      expect(before, hasLength(1));
      expect(await database.chunkRowsByIds(['a#0']), isNotEmpty);

      await repository.deleteNote('a');

      expect(await database.allNotes(), isEmpty);
      expect(await database.chunkRowsByIds(['a#0']), isEmpty);
    });
  });

  group('note paper', () {
    test('a chosen colour round-trips through a fresh repository', () async {
      final original = noteWith(
        'a',
        'The descaler is in the cupboard.',
        paper: 'yellow',
      );
      await repository.saveNote(original);

      final fresh = DriftNoteRepository(
        database: database,
        embeddingProviderId: 'test-embedder',
      );
      final loaded = (await fresh.getNote('a')).valueOrNull!;

      expect(loaded.paper, 'yellow');

      expect(loaded, original);
      expect(loaded.hashCode, original.hashCode);
      expect(loaded.toString(), contains('yellow'));
    });

    test('a note saved without a colour reads back null', () async {
      final original = noteWith('a', 'A note with no colour chosen.');
      await repository.saveNote(original);

      final loaded = (await repository.getNote('a')).valueOrNull!;

      expect(loaded.paper, isNull);
      expect(loaded, original);
    });

    test('saving only a colour leaves the rest of the note alone', () async {
      final body = bodyOf('A sentence long enough to be chunked.', 40);
      final original = noteWith('a', body, at: DateTime(2026, 5, 4, 9, 30));
      await repository.saveNote(original);

      final chunkIds = List.generate(100, (i) => 'a#$i');
      final chunksBefore = await database.chunkRowsByIds(chunkIds);
      expect(chunksBefore, isNotEmpty);

      await repository.saveNote(
        noteWith('a', body, at: original.updatedAt, paper: 'yellow'),
      );

      final loaded = (await repository.getNote('a')).valueOrNull!;
      expect(loaded.paper, 'yellow');
      expect(loaded.title, original.title);
      expect(loaded.body, original.body);
      expect(loaded.createdAt, original.createdAt);
      expect(loaded.updatedAt, original.updatedAt);

      final chunksAfter = await database.chunkRowsByIds(chunkIds);
      expect(
        [
          for (final chunk in chunksAfter)
            (
              chunk.id,
              chunk.chunkIndex,
              chunk.content,
              chunk.startOffset,
              chunk.endOffset,
              chunk.contentHash,
            ),
        ],
        [
          for (final chunk in chunksBefore)
            (
              chunk.id,
              chunk.chunkIndex,
              chunk.content,
              chunk.startOffset,
              chunk.endOffset,
              chunk.contentHash,
            ),
        ],
      );
    });

    test('an unknown or empty id survives unchanged', () async {
      for (final paper in ['chartreuse', '']) {
        await repository.saveNote(
          noteWith(
            'a',
            'A note whose colour this build does not know.',
            paper: paper,
          ),
        );

        final loaded = (await repository.getNote('a')).valueOrNull!;

        expect(loaded.paper, paper);
      }
    });
  });

  group('chunking on save', () {
    test('produces chunks whose offsets slice the body exactly', () async {
      final body = bodyOf('The kettle boils at one hundred degrees.', 60);
      await repository.saveNote(noteWith('a', body));

      final chunks = await database.chunkRowsByIds(
        List.generate(20, (i) => 'a#$i'),
      );

      expect(chunks, isNotEmpty);
      for (final chunk in chunks) {
        expect(
          body.substring(chunk.startOffset, chunk.endOffset),
          chunk.content,
          reason: 'chunk ${chunk.id} offsets do not match its text',
        );
      }
    });

    test('a blank note creates no chunks', () async {
      await repository.saveNote(noteWith('a', '   \n  '));

      final chunkIds = List.generate(5, (i) => 'a#$i');
      expect(await database.chunkRowsByIds(chunkIds), isEmpty);
    });

    test('offsets stay aligned after an edit grows the note', () async {
      final short = 'Tea is best at eighty degrees.';
      await repository.saveNote(noteWith('a', short));

      final long = '$short ${bodyOf('Coffee wants ninety four.', 30)}';
      await repository.saveNote(noteWith('a', long));

      final chunks = await database.chunkRowsByIds(
        List.generate(30, (i) => 'a#$i'),
      );
      for (final chunk in chunks) {
        expect(
          long.substring(chunk.startOffset, chunk.endOffset),
          chunk.content,
        );
      }
    });
  });

  group('keyword search', () {
    test('finds a note by an exact token', () async {
      await repository.saveNote(
        noteWith('espresso', 'I should buy descaler for the espresso machine.'),
      );
      await repository.saveNote(
        noteWith('garden', 'The tomatoes need watering twice a week.'),
      );
      await repository.saveNote(
        noteWith('bike', 'Replace the chain at two thousand kilometres.'),
      );

      final hits = (await repository.searchKeyword('descaler')).valueOrNull!;

      expect(hits, isNotEmpty);
      expect(hits.first.noteId, 'espresso');
    });

    test('ranks the note with the most matches first', () async {
      await repository.saveNote(
        noteWith('one-mention', 'The espresso machine is on the counter.'),
      );
      await repository.saveNote(
        noteWith(
          'many-mentions',
          'The espresso machine needs espresso beans. Espresso grind matters. '
              'Espresso pressure should be nine bar.',
        ),
      );

      final hits = (await repository.searchKeyword('espresso')).valueOrNull!;

      expect(hits.first.noteId, 'many-mentions');
    });

    test('works with no embeddings computed at all', () async {
      await repository.saveNote(
        noteWith('a', 'The spare key is under the third flowerpot.'),
      );

      expect(await database.anyEmbeddingCount(), 0);

      final hits = (await repository.searchKeyword('flowerpot')).valueOrNull!;

      expect(hits, hasLength(1));
      expect(hits.first.noteId, 'a');
    });

    test('a query full of FTS operators does not throw', () async {
      await repository.saveNote(
        noteWith('a', 'Notes about c++ and (parsing).'),
      );

      for (final query in [
        'c++',
        '"unclosed',
        '(notes)',
        'AND OR NOT',
        'a*b',
      ]) {
        final result = await repository.searchKeyword(query);
        expect(
          result.isErr,
          isFalse,
          reason: 'query "$query" should be sanitised, not thrown',
        );
      }
    });

    test('a blank query returns nothing rather than everything', () async {
      await repository.saveNote(noteWith('a', 'Some content here.'));

      final hits = (await repository.searchKeyword('   ')).valueOrNull!;

      expect(hits, isEmpty);
    });

    test('returns the offsets needed to highlight the match', () async {
      const body = 'First sentence about tea. Second sentence about coffee.';
      await repository.saveNote(noteWith('a', body));

      final hits = (await repository.searchKeyword('coffee')).valueOrNull!;

      expect(hits, hasLength(1));
      expect(
        body.substring(hits.first.start, hits.first.end),
        contains('coffee'),
      );
    });
  });

  group('embedding cache', () {
    test('pending chunks are exactly the unembedded ones', () async {
      await repository.saveNote(noteWith('a', bodyOf('Alpha beta gamma.', 40)));

      final pending = (await repository.pendingChunks()).valueOrNull!;
      expect(pending, isNotEmpty);

      final vectors = <String, Float32List>{
        for (final chunk in pending) chunk.id: Float32List.fromList([1, 0, 0]),
      };
      await repository.storeEmbeddings(vectors);

      final after = (await repository.pendingChunks()).valueOrNull!;
      expect(after, isEmpty);
    });

    test('re-storing the same embedding is idempotent', () async {
      await repository.saveNote(noteWith('a', bodyOf('Alpha beta gamma.', 40)));
      final pending = (await repository.pendingChunks()).valueOrNull!;
      final vectors = <String, Float32List>{
        for (final chunk in pending) chunk.id: Float32List.fromList([1, 0, 0]),
      };

      await repository.storeEmbeddings(vectors);
      final firstCount = await database.anyEmbeddingCount();
      await repository.storeEmbeddings(vectors);
      final secondCount = await database.anyEmbeddingCount();

      expect(secondCount, firstCount);
    });

    test('re-embedding an unchanged note is a no-op', () async {
      await repository.saveNote(noteWith('a', bodyOf('Stable text here.', 40)));
      final pending = (await repository.pendingChunks()).valueOrNull!;
      await repository.storeEmbeddings({
        for (final chunk in pending) chunk.id: Float32List.fromList([0, 1, 0]),
      });
      final before = await database.anyEmbeddingCount();

      await repository.saveNote(noteWith('a', bodyOf('Stable text here.', 40)));

      expect(await database.pendingEmbeddingCount('test-embedder'), 0);
      expect(await database.anyEmbeddingCount(), before);
    });

    test('editing one note does not invalidate an identical note', () async {
      const shared = 'This exact sentence appears in two different notes.';
      await repository.saveNote(
        noteWith('a', '$shared ${bodyOf('Extra.', 40)}'),
      );
      await repository.saveNote(
        noteWith('b', '$shared ${bodyOf('Extra.', 40)}'),
      );

      final pending = (await repository.pendingChunks(limit: 100)).valueOrNull!;
      await repository.storeEmbeddings({
        for (final chunk in pending) chunk.id: Float32List.fromList([1, 1, 0]),
      });
      final before = await database.anyEmbeddingCount();

      await repository.deleteNote('a');

      expect(await database.anyEmbeddingCount(), before);
    });

    test('orphaned vectors are pruned, shared ones are kept', () async {
      await repository.saveNote(noteWith('a', bodyOf('Unique to A.', 40)));
      await repository.saveNote(noteWith('b', bodyOf('Unique to B.', 40)));

      final pending = (await repository.pendingChunks(limit: 100)).valueOrNull!;
      await repository.storeEmbeddings({
        for (final chunk in pending) chunk.id: Float32List.fromList([1, 0, 0]),
      });
      final before = await database.anyEmbeddingCount();
      expect(before, greaterThan(0));

      await repository.deleteNote('a');

      final after = await database.anyEmbeddingCount();
      expect(after, lessThan(before));
      expect(after, greaterThan(0), reason: "note b's vectors must survive");
    });

    test('vectors from another model are reported as stale', () async {
      await repository.saveNote(noteWith('a', bodyOf('Some text.', 40)));
      final pending = (await repository.pendingChunks()).valueOrNull!;
      await repository.storeEmbeddings({
        for (final chunk in pending) chunk.id: Float32List.fromList([1, 0]),
      });

      final stale = (await repository.markStaleEmbeddings('a-different-model'))
          .valueOrNull!;
      final fresh = (await repository.markStaleEmbeddings('test-embedder'))
          .valueOrNull!;

      expect(stale, greaterThan(0));
      expect(fresh, 0);
    });
  });

  group('vector search', () {
    test('a stored vector is retrievable by a query vector', () async {
      await repository.saveNote(
        noteWith('espresso', 'Dial in the espresso grinder finer.'),
      );
      await repository.saveNote(
        noteWith('taxes', 'File the annual return before the deadline.'),
      );

      final pending = (await repository.pendingChunks(limit: 50)).valueOrNull!;

      final vectors = <String, Float32List>{};
      for (final chunk in pending) {
        vectors[chunk.id] = chunk.noteId == 'espresso'
            ? Float32List.fromList([1, 0])
            : Float32List.fromList([0, 1]);
      }
      await repository.storeEmbeddings(vectors);

      final service = VectorSearchService(
        database: database,
        providerId: 'test-embedder',
      );
      final hits = await service.search(Float32List.fromList([1, 0]), limit: 5);

      expect(hits, isNotEmpty);
      expect(hits.first.noteId, 'espresso');
    });

    test('vectors from another provider are not searched', () async {
      await repository.saveNote(noteWith('a', bodyOf('Anything at all.', 40)));
      final pending = (await repository.pendingChunks()).valueOrNull!;
      await repository.storeEmbeddings({
        for (final chunk in pending) chunk.id: Float32List.fromList([1, 0]),
      });

      final service = VectorSearchService(
        database: database,
        providerId: 'some-other-model',
      );
      final hits = await service.search(Float32List.fromList([1, 0]));

      expect(hits, isEmpty);
    });
  });

  group('pipeline', () {
    test('note text reaches a cited passage end to end', () async {
      const body =
          'The spare key is under the third flowerpot. '
          'The alarm code is the year we moved in.';
      await repository.saveNote(noteWith('house', body));

      final hits = (await repository.searchKeyword('flowerpot')).valueOrNull!;
      expect(hits, hasLength(1));

      final hit = hits.first;
      expect(body.substring(hit.start, hit.end), equals(hit.text));

      const builder = ContextBuilder(tokenBudget: 500);
      final context = builder.build([
        ContextCandidate(
          chunkId: hit.chunkId,
          noteId: hit.noteId,
          text: hit.text,
        ),
      ]);
      expect(context.passages, hasLength(1));
      expect(context.passages.first.marker, 1);
      expect(context.chunkIdForMarker(1), hit.chunkId);

      final markers = extractNumericMarkers(
        'The key is under a flowerpot [1].',
      );
      final cited = context.citedChunkIds(markers);
      final validation = validateCitations(
        cited: cited,
        retrieved: [hit.chunkId],
      );
      expect(validation.unknown, isEmpty);
      expect(validation.valid, {hit.chunkId});
    });
  });
}
