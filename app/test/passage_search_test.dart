library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/indexer.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/data/vector_search_service.dart';
import 'package:synapse_app/domain/ask_question.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/passage_search.dart';

import 'support/meaning_embedder.dart';
import 'support/test_harness.dart';

void main() {
  late var database = createTestDatabase();
  late MeaningEmbedder embedder;
  late DriftNoteRepository repository;
  late VectorSearchService vectorSearch;

  setUp(() {
    database = createTestDatabase();
    embedder = MeaningEmbedder();
    repository = DriftNoteRepository(
      database: database,
      embeddingProviderId: embedder.providerId,
    );
    vectorSearch = VectorSearchService(
      database: database,
      providerId: embedder.providerId,
    );
  });

  tearDown(() => database.close());

  Future<void> seed() async {
    await repository.saveNote(
      Note(
        id: MeaningEmbedder.noteId,
        title: 'Kettle',
        body: MeaningEmbedder.noteBody,
        updatedAt: DateTime(2026, 10, 3),
        createdAt: DateTime(2026, 10, 3),
      ),
    );
    await repository.saveNote(
      Note(
        id: MeaningEmbedder.otherId,
        title: 'Taxes',
        body: MeaningEmbedder.otherBody,
        updatedAt: DateTime(2026, 10, 3),
        createdAt: DateTime(2026, 10, 3),
      ),
    );
  }

  Future<void> index() => NoteIndexer(
    repository: repository,
    embedder: embedder,
    vectorSearch: vectorSearch,
  ).indexPending().then((_) {});

  PassageSearch search({int limit = 8}) => PassageSearch(
    repository: repository,
    vectorSearch: vectorSearch,
    embedder: embedder,
    limit: limit,
  );

  group('a query sharing no words with a note still finds that note', () {
    test('the vector half finds it, and the result says so', () async {
      await seed();
      await index();

      final keyword = (await repository.searchKeyword(
        MeaningEmbedder.paraphrase,
      )).valueOrNull;
      expect(
        keyword,
        isEmpty,
        reason: 'the paraphrase must share no token with either note',
      );

      final results = await search()(MeaningEmbedder.paraphrase);

      expect(results, isNotEmpty);
      expect(results.first.noteId, MeaningEmbedder.noteId);
      expect(
        results.first.matchReason,
        'meaning',
        reason: 'only the vector half could have found this',
      );
      expect(
        results.first.score,
        closeTo(1.0, 1e-9),
        reason: 'the declared meaning is an exact vector match',
      );
      expect(results.first.vectorRank, 1);
      expect(results.first.keywordRank, isNull);
    });
  });

  group('each result says which half of retrieval found it', () {
    test('the words, when nothing is indexed yet', () async {
      await seed();

      final results = await search()('kettle');

      expect(results.map((r) => r.noteId), contains(MeaningEmbedder.noteId));
      expect(results.first.matchReason, 'keywords');
      expect(results.first.vectorRank, isNull);
      expect(results.first.keywordRank, 1);
    });

    test('both, when the words and the meaning agree', () async {
      await seed();
      await index();

      final results = await search()('kettle');

      expect(results.first.noteId, MeaningEmbedder.noteId);
      expect(results.first.matchReason, 'keywords + meaning');
      expect(results.first.keywordRank, isNotNull);
      expect(results.first.vectorRank, isNotNull);
    });
  });

  group('the list and the ask flow run the same search', () {
    test(
      'the ask flow draws on exactly what the shared search returns',
      () async {
        await seed();
        await index();
        const question = 'Overfilling scalds badly';

        final shared = await search()(question);
        final ask = AskQuestion(
          repository: repository,
          vectorSearch: vectorSearch,
          llm: const ExtractiveLlmProvider(),
          embedder: embedder,
        );
        final events = await ask(question).toList();
        final sources = events.whereType<AnswerSources>().single;

        expect(
          [for (final p in sources.passages) p.chunkId],
          [for (final p in shared) p.chunkId],
        );
        expect(
          [for (final p in sources.passages) p.matchReason],
          [for (final p in shared) p.matchReason],
        );
        expect(
          [for (final p in sources.passages) p.score],
          [for (final p in shared) p.score],
        );
      },
    );
  });

  group('a narrowed search stays inside its scope', () {
    test('the same query, unnarrowed, does reach outside the scope', () async {
      await seed();
      await index();

      final wide = await search()(MeaningEmbedder.paraphrase);

      expect(
        wide.map((p) => p.noteId).toSet(),
        contains(MeaningEmbedder.noteId),
      );
    });

    test('narrowed to a note, no other note comes back', () async {
      await seed();
      await index();

      final narrow = await search()(
        MeaningEmbedder.paraphrase,
        noteIds: {MeaningEmbedder.otherId},
      );

      expect(
        narrow.map((p) => p.noteId).toSet(),
        isNot(contains(MeaningEmbedder.noteId)),
        reason: 'the kettle note is out of scope',
      );
      expect(narrow.every((p) => p.noteId == MeaningEmbedder.otherId), isTrue);
    });
  });
}
