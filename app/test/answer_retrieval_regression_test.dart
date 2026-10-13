library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/indexer.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/data/vector_search_service.dart';
import 'package:synapse_app/domain/ask_question.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/repositories.dart';
import 'package:synapse_app/presentation/notebook/indexing_providers.dart';
import 'package:synapse_core/synapse_core.dart';

import 'support/test_harness.dart';

class CountingEmbedder implements EmbeddingProvider {
  int texts = 0;

  int batches = 0;

  @override
  String get providerId => 'counting';

  @override
  int get dimensions => 4;

  @override
  Future<Result<Float32List>> embedOne(String text) async {
    texts++;
    batches++;
    return Ok(Float32List.fromList([1, 0, 0, 0]));
  }

  @override
  Future<Result<List<Float32List>>> embed(List<String> inputs) async {
    texts += inputs.length;
    batches++;
    return Ok([
      for (final _ in inputs) Float32List.fromList([1, 0, 0, 0]),
    ]);
  }
}

const pricingBody =
    'Met with Sarah about the new pricing tiers.\n\n'
    'We agreed to launch the pro plan at 20 dollars a month and keep the free '
    'tier.\n\n'
    'She will send the updated deck by Friday.';

void main() {
  late var database = createTestDatabase();
  late DriftNoteRepository repository;
  late LocalHashEmbeddingProvider embedder;
  late VectorSearchService vectorSearch;

  setUp(() {
    database = createTestDatabase();
    embedder = LocalHashEmbeddingProvider();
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

  Future<void> savePricingNote() => repository
      .saveNote(
        Note(
          id: 'pricing',
          title: 'Pricing meeting',
          body: pricingBody,
          updatedAt: DateTime(2026, 10, 3),
          createdAt: DateTime(2026, 10, 3),
        ),
      )
      .then((_) {});

  Future<Answer> ask(String question) async {
    final useCase = AskQuestion(
      repository: repository,
      vectorSearch: vectorSearch,
      llm: const ExtractiveLlmProvider(),
      embedder: embedder,
    );
    final events = await useCase(question).toList();
    return events.whereType<AnswerComplete>().single.answer;
  }

  group('bug 2: answers are found past the first line of a passage', () {
    setUp(savePricingNote);

    test('a question answered in the second paragraph is answered', () async {
      final answer = await ask('What did we agree about pricing?');

      expect(answer.text, isNot(notInNotesSentinel));
      expect(answer.citations, isNotEmpty);
    });

    test('an unambiguous question returns the answering sentence', () async {
      final answer = await ask('How much is the pro plan?');

      expect(answer.text.toLowerCase(), contains('20 dollars'));
      expect(answer.citations, isNotEmpty);
    });

    test('a question the note answers cites that note, whichever sentence '
        'is quoted', () async {
      final answer = await ask('What did we agree about pricing?');

      expect(answer.text, isNot(notInNotesSentinel));
      expect(answer.citations.first.noteId, 'pricing');
    });

    test(
      'questions whose answer sits in the third paragraph are answered',
      () async {
        final answer = await ask('When will she send the deck?');

        expect(answer.text.toLowerCase(), contains('friday'));
      },
    );

    test(
      'a question sharing no content word with the note is still declined',
      () async {
        final answer = await ask('How do I renew a passport?');

        expect(answer.text, notInNotesSentinel);
      },
    );
  });

  group('bug 1: a saved note is indexed without the user asking', () {
    test('the background indexer empties the pending queue', () async {
      await savePricingNote();
      expect(
        await database.pendingEmbeddingCount(embedder.providerId),
        greaterThan(0),
        reason: 'the fixture must start unindexed',
      );

      final background = BackgroundIndexer(
        NoteIndexer(
          repository: repository,
          embedder: embedder,
          vectorSearch: vectorSearch,
        ),
      );
      background.request();
      while (background.isRunning) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }

      expect(await database.pendingEmbeddingCount(embedder.providerId), 0);
    });

    test('rapid requests are coalesced rather than run once each', () async {
      await savePricingNote();
      final embedder2 = CountingEmbedder();
      final background = BackgroundIndexer(
        NoteIndexer(repository: repository, embedder: embedder2),
      );

      background.request();
      background.request();
      background.request();
      while (background.isRunning) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }

      expect(embedder2.texts, 1);
    });

    test('a second request after completion runs again', () async {
      await savePricingNote();
      final embedder2 = CountingEmbedder();
      final background = BackgroundIndexer(
        NoteIndexer(repository: repository, embedder: embedder2),
      );

      background.request();
      while (background.isRunning) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      final afterFirst = embedder2.batches;

      background.request();
      while (background.isRunning) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }

      expect(embedder2.batches, afterFirst);
    });
  });

  group('the note is findable both ways once indexed', () {
    test('keyword and vector retrieval both reach it', () async {
      await savePricingNote();
      await NoteIndexer(
        repository: repository,
        embedder: embedder,
        vectorSearch: vectorSearch,
      ).indexPending();

      final keyword = (await repository.searchKeyword(
        'pricing',
        limit: 5,
      )).valueOrNull!;
      final vector = await vectorSearch.search(
        (await embedder.embedOne('pricing')).valueOrNull!,
        limit: 5,
      );

      expect(keyword.map((h) => h.noteId), contains('pricing'));
      expect(vector.map((h) => h.noteId), contains('pricing'));
    });
  });
}
