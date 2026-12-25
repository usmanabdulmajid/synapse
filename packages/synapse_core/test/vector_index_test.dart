import 'package:synapse_core/synapse_core.dart';
import 'package:test/test.dart';

void main() {
  group('VectorIndex', () {
    test('is empty before anything is indexed', () {
      final index = VectorIndex();

      expect(index.isEmpty, isTrue);
      expect(index.length, 0);
      expect(index.dimensions, isNull);
      expect(index.search([1, 0]), isEmpty);
    });

    test('ranks an exact match first', () {
      final index = VectorIndex()
        ..upsert('north', [1, 0, 0])
        ..upsert('east', [0, 1, 0])
        ..upsert('up', [0, 0, 1]);

      final results = index.search([1, 0, 0]);

      expect(results, hasLength(3));
      expect(results.first.id, 'north');
      expect(results.first.score, closeTo(1.0, 1e-12));
    });

    test('limits results to k', () {
      final index = VectorIndex()
        ..upsert('a', [1, 0])
        ..upsert('b', [0.9, 0.1])
        ..upsert('c', [0, 1]);

      expect(index.search([1, 0], k: 2), hasLength(2));
      expect(index.search([1, 0], k: 99), hasLength(3));
    });

    test('filters ids before limiting the result set', () {
      final index = VectorIndex()
        ..upsert('best', [1, 0])
        ..upsert('second', [0.8, 0.6])
        ..upsert('third', [0, 1]);

      final hits = index.search([1, 0], k: 1, ids: {'second', 'third'});

      expect(hits.map((hit) => hit.id), ['second']);
    });

    test('drops results below minScore', () {
      final index = VectorIndex()
        ..upsert('aligned', [1, 0])
        ..upsert('orthogonal', [0, 1]);

      final results = index.search([1, 0], minScore: 0.5);

      expect(results.map((r) => r.id), ['aligned']);
    });

    test('is scale invariant because vectors are normalised on insert', () {
      final small = VectorIndex()..upsert('a', [1, 2, 3]);
      final large = VectorIndex()..upsert('a', [100, 200, 300]);

      expect(
        small.search([1, 2, 3]).first.score,
        closeTo(large.search([1, 2, 3]).first.score, 1e-12),
      );
    });

    test('breaks score ties on id for reproducible ordering', () {
      final index = VectorIndex()
        ..upsert('zebra', [1, 0])
        ..upsert('alpha', [1, 0]);

      expect(index.search([1, 0]).map((r) => r.id), ['alpha', 'zebra']);
    });

    test('upsert replaces an existing id rather than duplicating it', () {
      final index = VectorIndex()
        ..upsert('a', [1, 0])
        ..upsert('a', [0, 1]);

      expect(index.length, 1);
      expect(index.search([0, 1]).first.id, 'a');
    });

    test('remove reports whether the id was present', () {
      final index = VectorIndex()..upsert('a', [1, 0]);

      expect(index.remove('a'), isTrue);
      expect(index.remove('a'), isFalse);
      expect(index.isEmpty, isTrue);
    });

    test('clear resets both contents and dimensionality', () {
      final index = VectorIndex()
        ..upsert('a', [1, 0, 0])
        ..clear();

      expect(index.isEmpty, isTrue);
      expect(index.dimensions, isNull);

      index.upsert('b', [1, 0]);
      expect(index.dimensions, 2);
    });

    test('keeps insertion order in ids', () {
      final index = VectorIndex()
        ..upsert('first', [1, 0])
        ..upsert('second', [0, 1]);

      expect(index.ids, ['first', 'second']);
    });

    test('rejects a vector whose dimensions disagree with the index', () {
      final index = VectorIndex()..upsert('a', [1, 0, 0]);

      expect(
        () => index.upsert('b', [1, 0]),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message.toString(),
            'message',
            contains('dimensions'),
          ),
        ),
      );
    });

    test('rejects an empty vector', () {
      expect(
        () => VectorIndex().upsert('a', <double>[]),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('rejects a query whose dimensions disagree with the index', () {
      final index = VectorIndex()..upsert('a', [1, 0, 0]);

      expect(() => index.search([1, 0]), throwsA(isA<ArgumentError>()));
    });

    test('rejects a non-positive k', () {
      final index = VectorIndex()..upsert('a', [1, 0]);

      expect(() => index.search([1, 0], k: 0), throwsA(isA<ArgumentError>()));
      expect(() => index.search([1, 0], k: -1), throwsA(isA<ArgumentError>()));
    });

    test('ranks correctly across a few thousand vectors', () {
      final index = VectorIndex();
      for (var i = 0; i < 2000; i++) {
        index.upsert('chunk-$i', [(i + 2).toDouble(), 1, 0]);
      }
      index.upsert('needle', [1, 1, 0]);

      final results = index.search([1, 1, 0], k: 3);

      expect(index.length, 2001);
      expect(results.first.id, 'needle');
      expect(results.first.score, closeTo(1.0, 1e-12));
    });
  });
}
