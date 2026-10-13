import 'package:synapse_core/synapse_core.dart';
import 'package:test/test.dart';

void main() {
  final ranked = ['a', 'b', 'c', 'd'];
  final relevant = {'a', 'c'};

  group('precisionAtK', () {
    test('divides hits by k', () {
      expect(precisionAtK(ranked, relevant, 2), closeTo(0.5, 1e-12));
      expect(precisionAtK(ranked, relevant, 4), closeTo(0.5, 1e-12));
      expect(precisionAtK(ranked, relevant, 1), closeTo(1.0, 1e-12));
    });

    test('is zero when nothing was retrieved', () {
      expect(precisionAtK(const [], relevant, 5), 0);
    });

    test('is zero when nothing relevant was retrieved', () {
      expect(precisionAtK(ranked, {'zzz'}, 4), 0);
    });

    test('rejects a non-positive k', () {
      expect(
        () => precisionAtK(ranked, relevant, 0),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('recallAtK', () {
    test('is the fraction of relevant items found in the top k', () {
      expect(recallAtK(ranked, relevant, 2), closeTo(0.5, 1e-12));
      expect(recallAtK(ranked, relevant, 3), closeTo(1.0, 1e-12));
    });

    test('is zero when the relevant item sits below the cutoff', () {
      expect(recallAtK(ranked, {'d'}, 2), 0);
    });

    test('is vacuously 1.0 with no relevant items', () {
      expect(recallAtK(ranked, const {}, 2), 1.0);
    });

    test('rejects a non-positive k', () {
      expect(
        () => recallAtK(ranked, relevant, -1),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('reciprocalRank', () {
    test('is 1 when the first result is relevant', () {
      expect(reciprocalRank(ranked, {'a'}), 1.0);
    });

    test('is 1/position of the first relevant result', () {
      expect(reciprocalRank(ranked, {'c'}), closeTo(1 / 3, 1e-12));
    });

    test('is 0 when nothing is relevant', () {
      expect(reciprocalRank(ranked, {'zzz'}), 0);
    });
  });

  group('meanReciprocalRank', () {
    test('averages across queries', () {
      final mrr = meanReciprocalRank(
        [
          ['a', 'b'],
          ['x', 'y'],
        ],
        [
          {'b'},
          {'y'},
        ],
      );

      expect(mrr, closeTo(0.5, 1e-12));
    });

    test('is 0 with no queries', () {
      expect(meanReciprocalRank(const [], const []), 0);
    });

    test('rejects mismatched input lengths', () {
      expect(
        () => meanReciprocalRank([
          ['a'],
        ], const []),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('evaluateRetrieval', () {
    final queries = [
      EvalQuery(query: 'coffee spending', relevantIds: {'c1'}),
      EvalQuery(query: 'flight booking', relevantIds: {'c2'}),
    ];
    const corpus = {
      'coffee spending': ['c1', 'c9'],
      'flight booking': ['c8', 'c2'],
    };

    test('scores a retriever end to end', () {
      final evaluation = evaluateRetrieval(
        queries: queries,
        retrieve: (query) => corpus[query] ?? const [],
        k: 2,
      );

      expect(evaluation.outcomes, hasLength(2));
      expect(evaluation.outcomes.first.recall, closeTo(1.0, 1e-12));
      expect(evaluation.outcomes.first.reciprocalRank, closeTo(1.0, 1e-12));
      expect(evaluation.outcomes[1].recall, closeTo(1.0, 1e-12));
      expect(evaluation.outcomes[1].reciprocalRank, closeTo(0.5, 1e-12));
      expect(evaluation.meanRecall, closeTo(1.0, 1e-12));
      expect(evaluation.mrr, closeTo(0.75, 1e-12));
      expect(evaluation.misses, isEmpty);
    });

    test('reports the queries that failed', () {
      final evaluation = evaluateRetrieval(
        queries: queries,
        retrieve: (_) => const ['unrelated'],
        k: 2,
      );

      expect(evaluation.meanRecall, 0);
      expect(evaluation.misses, hasLength(2));
      expect(evaluation.misses.first.hasHit, isFalse);
    });

    test('penalises a retriever that misses below the cutoff', () {
      final evaluation = evaluateRetrieval(
        queries: [
          EvalQuery(query: 'coffee spending', relevantIds: {'c1'}),
        ],
        retrieve: (_) => const ['x', 'y', 'c1'],
        k: 2,
      );

      expect(evaluation.meanRecall, 0);
    });

    test('rejects an empty query set', () {
      expect(
        () => evaluateRetrieval(queries: const [], retrieve: (_) => const []),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('rejects an unlabelled query rather than inflating the score', () {
      expect(
        () => evaluateRetrieval(
          queries: [EvalQuery(query: 'unlabelled', relevantIds: const {})],
          retrieve: (_) => const ['a'],
        ),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message.toString(),
            'message',
            contains('no relevant ids'),
          ),
        ),
      );
    });

    test('rejects a non-positive k', () {
      expect(
        () => evaluateRetrieval(
          queries: queries,
          retrieve: (_) => const [],
          k: 0,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('exposes a readable summary', () {
      final evaluation = evaluateRetrieval(
        queries: queries,
        retrieve: (query) => corpus[query] ?? const [],
        k: 2,
      );

      expect(evaluation.toString(), contains('recall@2'));
    });
  });

  group('EvalQuery', () {
    test('stores an unmodifiable relevant set', () {
      final query = EvalQuery(query: 'coffee', relevantIds: {'c1'});

      expect(() => query.relevantIds.add('c2'), throwsUnsupportedError);
    });
  });
}
