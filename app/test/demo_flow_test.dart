library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/indexer.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/data/sample_notebook.dart';
import 'package:synapse_app/data/vector_search_service.dart';
import 'package:synapse_app/domain/ask_question.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/repositories.dart';
import 'package:synapse_core/synapse_core.dart';

import 'support/test_harness.dart';

class EchoFirstMarkerLlm implements LlmProvider {
  String? lastPrompt;

  @override
  String get providerId => 'echo';

  @override
  Future<bool> isConfigured() async => true;

  @override
  Stream<Result<String>> streamCompletion(String prompt) async* {
    lastPrompt = prompt;
    final marker = RegExp(r'^\[(\d+)\]', multiLine: true).firstMatch(prompt);
    if (marker == null) {
      yield const Ok(notInNotesSentinel);
      return;
    }
    yield Ok('According to the notes, that is recorded [${marker.group(1)}].');
  }
}

class FixedReplyLlm implements LlmProvider {
  FixedReplyLlm(this.reply);

  final String reply;

  @override
  String get providerId => 'fixed';

  @override
  Future<bool> isConfigured() async => true;

  @override
  Stream<Result<String>> streamCompletion(String prompt) async* {
    yield Ok(reply);
  }
}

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

  Future<IndexSummary> loadSamples() async {
    final demo = DemoNotebook(
      repository: repository,
      indexer: NoteIndexer(
        repository: repository,
        embedder: embedder,
        vectorSearch: vectorSearch,
      ),
    );
    final result = await demo.load();
    expect(result.isErr, isFalse, reason: 'loading samples should succeed');
    return result.valueOrNull!;
  }

  AskQuestion askWith(LlmProvider llm) => AskQuestion(
    repository: repository,
    vectorSearch: vectorSearch,
    llm: llm,
    embedder: embedder,
  );

  Future<Answer> answerFor(String question, LlmProvider llm) async {
    final events = await askWith(llm)(question).toList();
    final complete = events.whereType<AnswerComplete>();
    expect(
      complete,
      isNotEmpty,
      reason: 'the ask flow should always reach a terminal answer',
    );
    return complete.single.answer;
  }

  group('loading', () {
    test('indexes every sample note completely', () async {
      final summary = await loadSamples();

      expect(summary.isComplete, isTrue);
      expect(summary.remaining, 0);
      expect(
        (await repository.listNotes()).valueOrNull,
        hasLength(sampleNotebook.length),
      );

      expect(await database.pendingEmbeddingCount(embedder.providerId), 0);
      expect(await database.anyEmbeddingCount(), greaterThan(0));
    });

    test('re-indexing the loaded samples is a no-op', () async {
      await loadSamples();
      final before = await database.anyEmbeddingCount();

      final indexer = NoteIndexer(
        repository: repository,
        embedder: embedder,
        vectorSearch: vectorSearch,
      );
      final summary = (await indexer.indexPending()).valueOrNull!;

      expect(summary.embedded, 0);
      expect(await database.anyEmbeddingCount(), before);
    });
  });

  group('retrieval over the sample notebook', () {
    test('an exact token is found by keyword', () async {
      await loadSamples();

      final hits = (await repository.searchKeyword('front door code'))
          .valueOrNull!;

      expect(hits, isNotEmpty);
      expect(hits.first.noteId, 'demo-move-in');
      expect(hits.first.text, contains('4417'));
    });

    test('vector search reaches the topical note', () async {
      await loadSamples();

      final embedding = (await embedder.embedOne('flowerpot')).valueOrNull!;
      final hits = await vectorSearch.search(embedding, limit: 10);

      expect(hits, isNotEmpty);
      expect(hits.map((hit) => hit.noteId), contains('demo-move-in'));
    });

    test('keyword results carry offsets that slice the note body', () async {
      await loadSamples();

      final hits = (await repository.searchKeyword('flowerpot')).valueOrNull!;
      final hit = hits.first;
      final note = (await repository.getNote(hit.noteId)).valueOrNull!;

      expect(note.body.substring(hit.start, hit.end), hit.text);
    });
  });

  group('the default answerer, with no API key', () {
    const answerer = ExtractiveLlmProvider();

    test('answers a question the notes cover, with a citation', () async {
      await loadSamples();

      final answer = await answerFor('Where is the spare key kept?', answerer);

      expect(answer.citations, isNotEmpty);
      expect(answer.citations.first.noteId, 'demo-move-in');
      expect(answer.text, contains('flowerpot'));
      expect(answer.rejectedMarkers, isEmpty);
    });

    test('answers from the right note when two notes overlap', () async {
      await loadSamples();

      final tea = await answerFor('What temperature for green tea?', answerer);

      expect(tea.citations, isNotEmpty);
      expect(tea.citations.first.noteId, 'demo-tea');
      expect(tea.text.toLowerCase(), contains('green tea'));
    });

    test('finds a passage buried mid-note', () async {
      await loadSamples();

      final answer = await answerFor(
        'When should I replace the bike chain?',
        answerer,
      );

      expect(answer.citations, isNotEmpty);
      expect(answer.citations.first.noteId, 'demo-bike');
    });

    test('refuses questions the notes cannot answer', () async {
      await loadSamples();

      for (final question in [
        'How do I file my annual tax return?',
        'What is my wifi password?',
        'What is the capital of France?',
      ]) {
        final answer = await answerFor(question, answerer);

        expect(
          answer.text,
          notInNotesSentinel,
          reason:
              'a question with no support in the notes must be refused, '
              'not answered: "$question"',
        );
        expect(answer.citations, isEmpty);
      }
    });

    test('is usable with no key and no network', () async {
      expect(await answerer.isConfigured(), isTrue);
      expect(answerer.providerId, 'extractive-demo');
    });
  });

  group('citations point at real text', () {
    test('every citation resolves to the offsets it claims', () async {
      await loadSamples();

      final answer = await answerFor(
        'Where is the spare key kept?',
        const ExtractiveLlmProvider(),
      );
      expect(answer.citations, isNotEmpty);

      for (final citation in answer.citations) {
        final chunk = (await repository.getChunk(citation.chunkId)).valueOrNull;
        expect(chunk, isNotNull, reason: 'cited chunk must exist');
        expect(chunk!.noteId, citation.noteId);
        expect(chunk.start, citation.start);
        expect(chunk.end, citation.end);

        final body = (await repository.getNote(citation.noteId))
            .valueOrNull!
            .body;

        expect(body.substring(citation.start, citation.end), chunk.text);
      }
    });
  });

  group('prompt construction', () {
    test('leads with the passage that answers the question', () async {
      await loadSamples();
      final llm = EchoFirstMarkerLlm();

      await answerFor('What is the front door code?', llm);

      final prompt = llm.lastPrompt!;

      expect(prompt, contains('4417'));
      final firstPassage = RegExp(
        r'^\[1\] (.*)$',
        multiLine: true,
      ).firstMatch(prompt)!.group(1)!;
      expect(firstPassage, contains('4417'));
      expect(prompt, contains('ONLY the numbered passages'));
    });

    test('a hallucinated marker is caught end to end', () async {
      await loadSamples();

      final answer = await answerFor(
        'What is the front door code?',
        FixedReplyLlm('The code is 4417 [99].'),
      );

      expect(answer.rejectedMarkers, contains(99));
      expect(answer.isFullyCited, isFalse);
    });
  });
}
