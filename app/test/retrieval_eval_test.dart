library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/indexer.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/data/vector_search_service.dart';
import 'package:synapse_app/domain/ask_question.dart';
import 'package:synapse_app/domain/passage_search.dart';
import 'package:synapse_core/synapse_core.dart';

import 'support/test_harness.dart';

final _cases = <EvalQuery>[
  EvalQuery(
    query: 'What is the front door code?',
    relevantIds: {'demo-move-in'},
  ),
  EvalQuery(
    query: 'Where is the spare key kept?',
    relevantIds: {'demo-move-in'},
  ),
  EvalQuery(
    query: 'What temperature for green tea?',
    relevantIds: {'demo-tea'},
  ),
  EvalQuery(
    query: 'How hot should the water be for green tea?',
    relevantIds: {'demo-tea'},
  ),
  EvalQuery(
    query: 'When should I replace the bike chain?',
    relevantIds: {'demo-bike'},
  ),
  EvalQuery(
    query: 'What tyre pressure for the road tyres?',
    relevantIds: {'demo-bike'},
  ),
  EvalQuery(
    query: 'How much espresso should I get out of a shot?',
    relevantIds: {'demo-espresso'},
  ),

  EvalQuery(query: 'How hot should the water be?', relevantIds: {'demo-tea'}),
  EvalQuery(
    query: 'My bike is making a grinding noise on the drivetrain',
    relevantIds: {'demo-bike'},
  ),
];

void main() {
  late var database = createTestDatabase();
  late DriftNoteRepository repository;
  late LocalHashEmbeddingProvider embedder;
  late VectorSearchService vectorSearch;

  setUp(() async {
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
    final loaded = await DemoNotebook(
      repository: repository,
      indexer: NoteIndexer(
        repository: repository,
        embedder: embedder,
        vectorSearch: vectorSearch,
      ),
    ).load();
    expect(loaded.isErr, isFalse, reason: 'the sample notebook must load');
  });

  tearDown(() => database.close());

  Future<List<String>> retrieveNotes(String query) async {
    final useCase = AskQuestion(
      repository: repository,
      vectorSearch: vectorSearch,
      llm: const ExtractiveLlmProvider(),
      embedder: embedder,
    );
    final events = await useCase(query).toList();
    final sources = events.whereType<AnswerSources>().firstOrNull;
    if (sources == null) return const <String>[];

    final ranked = <String>[];
    for (final passage in sources.passages) {
      if (!ranked.contains(passage.noteId)) ranked.add(passage.noteId);
    }
    return ranked;
  }

  group('retrieval quality on the sample notebook', () {
    late RetrievalEvaluation evaluation;

    setUp(() async {
      final ranked = <String, List<String>>{};
      for (final c in _cases) {
        ranked[c.query] = await retrieveNotes(c.query);
      }
      evaluation = evaluateRetrieval(
        queries: _cases,
        k: 5,
        retrieve: (query) => ranked[query] ?? const <String>[],
      );
    });

    test('every query finds its note in the top 5', () {
      expect(
        evaluation.meanRecall,
        greaterThanOrEqualTo(1.0),
        reason:
            'misses: ${evaluation.misses.map((m) => m.query.query).toList()}',
      );
    });

    test('most queries find their note first', () {
      expect(
        evaluation.mrr,
        greaterThanOrEqualTo(0.66),
        reason: 'per-query rank:\n${evaluation.outcomes.join('\n')}',
      );
    });

    test('reports the numbers, so they can be checked rather than trusted', () {
      // ignore: avoid_print
      print(
        'retrieval on the sample notebook (note-level, k=5, '
        '${embedder.providerId}):\n'
        '  recall@5 = ${evaluation.meanRecall.toStringAsFixed(3)}\n'
        '  MRR      = ${evaluation.mrr.toStringAsFixed(3)}\n'
        '${evaluation.outcomes.map((o) => '  $o').join('\n')}',
      );

      expect(evaluation.outcomes, hasLength(_cases.length));
    });
  });

  group('what the numbers say about each half of retrieval', () {
    test('keyword alone already ranks the labelled notes well', () async {
      final ranked = <String, List<String>>{};
      for (final c in _cases) {
        final hits = (await repository.searchKeyword(
          c.query,
          limit: 10,
        )).valueOrNull!;
        final seen = <String>[];
        for (final h in hits) {
          if (!seen.contains(h.noteId)) seen.add(h.noteId);
        }
        ranked[c.query] = seen;
      }

      final keywordOnly = evaluateRetrieval(
        queries: _cases,
        k: 5,
        retrieve: (query) => ranked[query] ?? const <String>[],
      );

      // ignore: avoid_print
      print(
        'keyword-only: recall@5=${keywordOnly.meanRecall.toStringAsFixed(3)} '
        'MRR=${keywordOnly.mrr.toStringAsFixed(3)}',
      );
      expect(keywordOnly.meanRecall, greaterThanOrEqualTo(1.0));
    });

    test(
      'the vector half earns its place on paraphrases, not on tokens',
      () async {
        Future<List<String>> keywordNotes(String q) async {
          final hits = (await repository.searchKeyword(
            q,
            limit: 10,
          )).valueOrNull!;
          final seen = <String>[];
          for (final h in hits) {
            if (!seen.contains(h.noteId)) seen.add(h.noteId);
          }
          return seen;
        }

        Future<List<String>> vectorNotes(String q) async {
          final embedding = (await embedder.embedOne(q)).valueOrNull;
          if (embedding == null || embedding.isEmpty) return const <String>[];
          final hits = await vectorSearch.search(embedding, limit: 10);
          final seen = <String>[];
          for (final h in hits) {
            if (!seen.contains(h.noteId)) seen.add(h.noteId);
          }
          return seen;
        }

        final keywordOnToken = await keywordNotes(
          'What is the front door code?',
        );
        final vectorOnToken = await vectorNotes('What is the front door code?');

        const paraphrase = 'How hot should the water be?';
        final keywordOnParaphrase = await keywordNotes(paraphrase);
        final vectorOnParaphrase = await vectorNotes(paraphrase);

        // ignore: avoid_print
        print(
          'per-half detail:\n'
          '  token query, keyword: ${keywordOnToken.take(3).join(" > ")}\n'
          '  token query, vector:  ${vectorOnToken.take(3).join(" > ")}\n'
          '  paraphrase, keyword:  ${keywordOnParaphrase.take(3).join(" > ")}\n'
          '  paraphrase, vector:   ${vectorOnParaphrase.take(3).join(" > ")}',
        );

        expect(keywordOnToken.first, 'demo-move-in');
        expect(vectorOnToken.first, 'demo-move-in');

        expect(
          vectorOnParaphrase.first,
          'demo-tea',
          reason: 'the vector half should carry paraphrases',
        );
        expect(
          keywordOnParaphrase.first,
          isNot('demo-tea'),
          reason:
              'if keyword now ranks a pure paraphrase first, the case for the '
              'vector half has changed and this test should be revisited',
        );
      },
    );
  });

  group('a narrowed search cannot return an out-of-scope note', () {
    late PassageSearch search;

    setUp(() {
      search = PassageSearch(
        repository: repository,
        vectorSearch: vectorSearch,
        embedder: embedder,
        limit: 8,
      );
    });

    test('the same query, unnarrowed, does reach outside the scope', () async {
      final wide = await search('water');
      final notes = {for (final passage in wide) passage.noteId};

      expect(
        notes,
        containsAll(<String>{'demo-coffee', 'demo-tea'}),
        reason: 'the wide search must reach both temperature notes',
      );

      // ignore: avoid_print
      print(
        'narrowing: unnarrowed "water" -> ${notes.join(", ")} '
        '(${wide.length} passages)',
      );
    });

    test('narrowed to one note, nothing outside it comes back', () async {
      final narrow = await search('water', noteIds: {'demo-tea'});
      final notes = {for (final passage in narrow) passage.noteId};

      expect(narrow, isNotEmpty, reason: 'the scope contains the right note');
      expect(notes, {
        'demo-tea',
      }, reason: 'a narrowed search returned a note that is out of scope');

      // ignore: avoid_print
      print(
        'narrowing: "water" narrowed to demo-tea -> ${notes.join(", ")} '
        '(${narrow.length} passages)',
      );
    });
  });
}
