library;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/failure.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/data/vector_search_service.dart';
import 'package:synapse_app/domain/ask_question.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/repositories.dart';
import 'package:synapse_core/synapse_core.dart';

import 'support/test_harness.dart';

class ScriptedLlm implements LlmProvider {
  ScriptedLlm(this.chunks, {this.failWith});

  final List<String> chunks;
  final Failure? failWith;

  String? lastPrompt;

  @override
  String get providerId => 'scripted';

  @override
  Future<bool> isConfigured() async => true;

  @override
  Stream<Result<String>> streamCompletion(String prompt) async* {
    lastPrompt = prompt;
    for (final chunk in chunks) {
      yield Ok(chunk);
    }
    if (failWith != null) yield Err(failWith!);
  }
}

class FixedEmbedder implements EmbeddingProvider {
  FixedEmbedder([this.vector]);

  final Float32List? vector;

  @override
  String get providerId => 'fixed';

  @override
  int get dimensions => vector?.length ?? 0;

  @override
  Future<Result<Float32List>> embedOne(String text) async =>
      Ok(vector ?? Float32List(0));

  @override
  Future<Result<List<Float32List>>> embed(List<String> texts) async =>
      Ok([for (final _ in texts) vector ?? Float32List(0)]);
}

void main() {
  late var database = createTestDatabase();
  late DriftNoteRepository repository;

  setUp(() {
    database = createTestDatabase();
    repository = DriftNoteRepository(
      database: database,
      embeddingProviderId: 'fixed',
    );
  });

  tearDown(() => database.close());

  AskQuestion askWith(LlmProvider llm, {EmbeddingProvider? embedder}) {
    final active = embedder ?? FixedEmbedder();
    return AskQuestion(
      repository: repository,
      vectorSearch: VectorSearchService(
        database: database,
        providerId: active.providerId,
      ),
      llm: llm,
      embedder: active,
    );
  }

  Future<void> seedKeyNote() => repository.saveNote(
    Note(
      id: 'house',
      title: 'House',
      body: 'The spare key is under the third flowerpot.',
      updatedAt: DateTime(2026, 10, 3),
      createdAt: DateTime(2026, 10, 3),
    ),
  );

  Future<List<AskEvent>> collect(Stream<AskEvent> stream) => stream.toList();

  group('ask flow', () {
    test(
      'a grounded answer arrives with a citation to the source note',
      () async {
        await seedKeyNote();
        final llm = ScriptedLlm([
          'The spare key is under ',
          'the flowerpot [1].',
        ]);

        final events = await collect(askWith(llm)('Where is the spare key?'));

        final complete = events.whereType<AnswerComplete>().single;
        expect(
          complete.answer.text,
          'The spare key is under the flowerpot [1].',
        );
        expect(complete.answer.citations, hasLength(1));
        expect(complete.answer.citations.first.noteId, 'house');
        expect(complete.answer.citations.first.marker, 1);
        expect(complete.answer.rejectedMarkers, isEmpty);
        expect(complete.answer.isFullyCited, isTrue);
      },
    );

    test('the citation carries the offsets of the cited passage', () async {
      await seedKeyNote();
      final llm = ScriptedLlm(['Under the flowerpot [1].']);

      final events = await collect(askWith(llm)('spare key'));
      final citation = events
          .whereType<AnswerComplete>()
          .single
          .answer
          .citations
          .single;

      expect(citation.start, lessThan(citation.end));
      expect(citation.snippet, contains('flowerpot'));
    });

    test('text streams incrementally rather than arriving at once', () async {
      await seedKeyNote();
      final llm = ScriptedLlm(['alpha ', 'beta ', 'gamma [1]']);

      final events = await collect(askWith(llm)('key'));

      expect(events.whereType<AnswerDelta>().map((d) => d.text).toList(), [
        'alpha ',
        'beta ',
        'gamma [1]',
      ]);
    });

    test('sources are announced before any text arrives', () async {
      await seedKeyNote();
      final llm = ScriptedLlm(['Answer [1]']);

      final events = await collect(askWith(llm)('flowerpot'));
      final firstSourceIndex = events.indexWhere((e) => e is AnswerSources);
      final firstDeltaIndex = events.indexWhere((e) => e is AnswerDelta);

      expect(firstSourceIndex, 0);
      expect(
        firstDeltaIndex,
        greaterThan(firstSourceIndex),
        reason: 'the UI should be able to show sources while text streams',
      );
    });

    test('a hallucinated citation is reported, not rendered', () async {
      await seedKeyNote();

      final llm = ScriptedLlm(['The key is in the shed [7].']);

      final events = await collect(askWith(llm)('Where is the key?'));
      final answer = events.whereType<AnswerComplete>().single.answer;

      expect(answer.rejectedMarkers, [7]);
      expect(answer.isFullyCited, isFalse);
      expect(answer.citations, isEmpty);
    });

    test('a partially hallucinated answer keeps its real citations', () async {
      await seedKeyNote();
      final llm = ScriptedLlm([
        'Under the flowerpot [1], and also the shed [4].',
      ]);

      final events = await collect(askWith(llm)('key'));
      final answer = events.whereType<AnswerComplete>().single.answer;

      expect(answer.citations, hasLength(1));
      expect(answer.rejectedMarkers, [4]);
      expect(answer.isFullyCited, isFalse);
    });

    test('an uncited answer is flagged as uncited', () async {
      await seedKeyNote();
      final llm = ScriptedLlm(['The key is under a flowerpot somewhere.']);

      final events = await collect(askWith(llm)('key'));
      final answer = events.whereType<AnswerComplete>().single.answer;

      expect(answer.citations, isEmpty);
      expect(answer.rejectedMarkers, isEmpty);
      expect(answer.isUncited, isTrue);
    });

    test('the refusal sentinel passes through as an answer', () async {
      await seedKeyNote();
      final llm = ScriptedLlm([notInNotesSentinel]);

      final events = await collect(askWith(llm)('What is the wifi password?'));
      final answer = events.whereType<AnswerComplete>().single.answer;

      expect(answer.text, notInNotesSentinel);

      expect(events.whereType<AnswerFailed>(), isEmpty);
    });

    test(
      'a question the notes cannot answer yields the sentinel, no model call',
      () async {
        await seedKeyNote();
        final llm = ScriptedLlm(['should not be reached']);

        final events = await collect(askWith(llm)('quantum chromodynamics'));
        final answer = events.whereType<AnswerComplete>().single.answer;

        expect(answer.text, notInNotesSentinel);
        expect(
          llm.lastPrompt,
          isNull,
          reason: 'no context means no generation',
        );
      },
    );

    test(
      'an empty notebook yields the sentinel rather than an error',
      () async {
        final llm = ScriptedLlm(['should not be reached']);

        final events = await collect(askWith(llm)('anything at all'));

        expect(events.whereType<AnswerFailed>(), isEmpty);
        expect(
          events.whereType<AnswerComplete>().single.answer.text,
          notInNotesSentinel,
        );
      },
    );

    test('an empty question fails without calling anything', () async {
      await seedKeyNote();
      final llm = ScriptedLlm(['unused']);

      final events = await collect(askWith(llm)('   '));

      expect(events.whereType<AnswerFailed>(), hasLength(1));
      expect(llm.lastPrompt, isNull);
    });

    test('a mid-stream failure keeps the text that already arrived', () async {
      await seedKeyNote();
      final llm = ScriptedLlm([
        'The spare key is ',
      ], failWith: const NetworkFailure('socket closed'));

      final events = await collect(askWith(llm)('key'));
      final deltas = events.whereType<AnswerDelta>().map((d) => d.text).join();
      final failures = events.whereType<AnswerFailed>();

      expect(deltas, 'The spare key is ');
      expect(failures, hasLength(1));
      expect(failures.single.failure, isA<NetworkFailure>());
    });

    test(
      'a failure with no text at all is a failure, not an empty answer',
      () async {
        await seedKeyNote();
        final llm = ScriptedLlm(const [], failWith: const InvalidKeyFailure());

        final events = await collect(askWith(llm)('key'));

        expect(events.whereType<AnswerComplete>(), isEmpty);
        expect(
          events.whereType<AnswerFailed>().single.failure,
          isA<InvalidKeyFailure>(),
        );
      },
    );
  });

  group('prompt sent to the model', () {
    test('contains only retrieved passages, numbered from 1', () async {
      await repository.saveNote(
        Note(
          id: 'house',
          title: 'House',
          body: 'The spare key is under the third flowerpot.',
          updatedAt: DateTime(2026, 10, 3),
          createdAt: DateTime(2026, 10, 3),
        ),
      );
      await repository.saveNote(
        Note(
          id: 'unrelated',
          title: 'Shopping',
          body: 'Buy tomatoes and bread on Saturday morning.',
          updatedAt: DateTime(2026, 10, 3),
          createdAt: DateTime(2026, 10, 3),
        ),
      );
      final llm = ScriptedLlm(['ok [1]']);

      await collect(askWith(llm)('flowerpot'));

      final prompt = llm.lastPrompt!;
      expect(prompt, contains('[1]'));
      expect(prompt, contains('flowerpot'));

      expect(prompt, isNot(contains('tomatoes')));
      expect(prompt, contains('ONLY the numbered passages'));
    });

    test('never includes a marker the model was not offered', () async {
      await seedKeyNote();
      final llm = ScriptedLlm(['ok [1]']);

      await collect(askWith(llm)('key'));

      final markerCount = RegExp(
        r'^\[\d+\]',
        multiLine: true,
      ).allMatches(llm.lastPrompt!).length;
      expect(markerCount, 1);
    });
  });

  group('hybrid retrieval inside the ask flow', () {
    test('a vector-only match still reaches the model', () async {
      await seedKeyNote();

      final chunk = (await repository.pendingChunks()).valueOrNull!.single;
      await repository.storeEmbeddings({
        chunk.id: Float32List.fromList([1, 0]),
      });
      final embedder = FixedEmbedder(Float32List.fromList([1, 0]));
      final llm = ScriptedLlm(['Under the flowerpot [1]']);

      final events = await collect(
        askWith(llm, embedder: embedder)('where did I put the thing'),
      );

      expect(
        events.whereType<AnswerComplete>().single.answer.citations,
        hasLength(1),
      );
      expect(llm.lastPrompt, isNotNull);
    });
  });

  group('extractive demo provider', () {
    test('answers from the context without any network', () async {
      await seedKeyNote();
      const llm = ExtractiveLlmProvider();

      final events = await collect(askWith(llm)('Where is the spare key?'));
      final answer = events.whereType<AnswerComplete>().single.answer;

      expect(answer.text, contains('flowerpot'));

      expect(answer.citations, isNotEmpty);
      expect(answer.isFullyCited, isTrue);
    });

    test(
      'refuses when the context has nothing to do with the question',
      () async {
        await seedKeyNote();
        const llm = ExtractiveLlmProvider();

        final events = await collect(
          askWith(llm)('explain the tax treatment of crypto losses'),
        );
        final answer = events.whereType<AnswerComplete>().single.answer;

        expect(answer.text, notInNotesSentinel);
      },
    );

    test('reports itself as configured, because it needs no key', () async {
      const llm = ExtractiveLlmProvider();
      expect(await llm.isConfigured(), isTrue);
    });
  });
}
