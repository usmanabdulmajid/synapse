import 'package:synapse_core/synapse_core.dart';
import 'package:test/test.dart';

class _FakeKeywordSearch implements KeywordSearch {
  _FakeKeywordSearch(this.results);

  final Map<String, List<String>> results;
  final List<String> queries = <String>[];
  final List<int> limits = <int>[];

  @override
  List<String> search(String query, {int limit = 10}) {
    queries.add(query);
    limits.add(limit);
    return (results[query] ?? const <String>[]).take(limit).toList();
  }
}

VectorIndex _index(Map<String, List<double>> vectors) {
  final index = VectorIndex();
  vectors.forEach(index.upsert);
  return index;
}

void main() {
  group('HybridRetriever', () {
    final vectors = <String, List<double>>{
      'a': [1, 0],
      'b': [0, 1],
      'c': [0.8, 0.6],
    };

    test('falls back to vector-only when no lexical search is configured', () {
      final retriever = HybridRetriever(vectorIndex: _index(vectors));

      final results = retriever.search(queryEmbedding: [1, 0], queryText: 'a');

      expect(results.map((r) => r.chunkId), ['a', 'c', 'b']);
      expect(results.every((r) => r.keywordRank == null), isTrue);
      expect(results.first.vectorRank, 1);
    });

    test('keeps native similarity scores in vector-only mode', () {
      final retriever = HybridRetriever(vectorIndex: _index(vectors));

      final results = retriever.search(queryEmbedding: [1, 0]);

      expect(results.first.score, closeTo(1.0, 1e-12));
      expect(results.last.score, closeTo(0.0, 1e-12));
    });

    test('does not query the lexical side for blank query text', () {
      final keyword = _FakeKeywordSearch({
        '': ['b'],
      });
      final retriever = HybridRetriever(
        vectorIndex: _index(vectors),
        keywordSearch: keyword,
      );

      retriever.search(queryEmbedding: [1, 0], queryText: '   ');

      expect(keyword.queries, isEmpty);
    });

    test('does not query the lexical side when no query text is given', () {
      final keyword = _FakeKeywordSearch({
        'a': ['b'],
      });
      final retriever = HybridRetriever(
        vectorIndex: _index(vectors),
        keywordSearch: keyword,
      );

      retriever.search(queryEmbedding: [1, 0]);

      expect(keyword.queries, isEmpty);
    });

    test('promotes a chunk that both retrievers found', () {
      final keyword = _FakeKeywordSearch({
        'a': ['b', 'a'],
      });
      final retriever = HybridRetriever(
        vectorIndex: _index(vectors),
        keywordSearch: keyword,
      );

      final results = retriever.search(queryEmbedding: [1, 0], queryText: 'a');

      expect(results.first.chunkId, 'a');
      expect(results.first.matchedBoth, isTrue);
      expect(results.first.vectorRank, 1);
      expect(results.first.keywordRank, 2);
    });

    test('surfaces a lexical-only hit that vector search ranked last', () {
      final keyword = _FakeKeywordSearch({
        'a': ['b'],
      });
      final retriever = HybridRetriever(
        vectorIndex: _index(vectors),
        keywordSearch: keyword,
      );

      final results = retriever.search(queryEmbedding: [1, 0], queryText: 'a');

      final b = results.firstWhere((r) => r.chunkId == 'b');
      final c = results.firstWhere((r) => r.chunkId == 'c');

      expect(b.vectorRank, 3);
      expect(b.keywordRank, 1);
      expect(results.indexOf(b), lessThan(results.indexOf(c)));
    });

    test('reports provenance for every candidate', () {
      final keyword = _FakeKeywordSearch({
        'a': ['b', 'a'],
      });
      final retriever = HybridRetriever(
        vectorIndex: _index(vectors),
        keywordSearch: keyword,
      );

      final results = retriever.search(queryEmbedding: [1, 0], queryText: 'a');
      final c = results.firstWhere((r) => r.chunkId == 'c');

      expect(c.keywordRank, isNull);
      expect(c.matchedBoth, isFalse);
    });

    test('respects the result limit', () {
      final retriever = HybridRetriever(vectorIndex: _index(vectors));

      expect(retriever.search(queryEmbedding: [1, 0], limit: 2), hasLength(2));
    });

    test('bounds how deep each retriever looks', () {
      final keyword = _FakeKeywordSearch({
        'a': ['b', 'a'],
      });
      final retriever = HybridRetriever(
        vectorIndex: _index(vectors),
        keywordSearch: keyword,
      );

      retriever.search(queryEmbedding: [1, 0], queryText: 'a', candidates: 1);

      expect(keyword.limits, [1]);
    });

    test('returns lexical results when the vector index is empty', () {
      final keyword = _FakeKeywordSearch({
        'a': ['x', 'y'],
      });
      final retriever = HybridRetriever(
        vectorIndex: VectorIndex(),
        keywordSearch: keyword,
      );

      final results = retriever.search(queryEmbedding: [1, 0], queryText: 'a');

      expect(results.map((r) => r.chunkId), ['x', 'y']);
      expect(results.first.keywordRank, 1);
      expect(results.first.vectorRank, isNull);
    });

    test('falls back to vector results when lexical search finds nothing', () {
      final retriever = HybridRetriever(
        vectorIndex: _index(vectors),
        keywordSearch: _FakeKeywordSearch(const {}),
      );

      final results = retriever.search(
        queryEmbedding: [1, 0],
        queryText: 'nothing',
      );

      expect(results.map((r) => r.chunkId), ['a', 'c', 'b']);
      expect(results.every((r) => r.keywordRank == null), isTrue);
    });

    test('returns nothing when both retrievers come up empty', () {
      final retriever = HybridRetriever(
        vectorIndex: VectorIndex(),
        keywordSearch: _FakeKeywordSearch(const {}),
      );

      expect(
        retriever.search(queryEmbedding: [1, 0], queryText: 'nothing'),
        isEmpty,
      );
    });

    test('honours weights that favour the lexical ranking', () {
      final keyword = _FakeKeywordSearch({
        'a': ['b'],
      });
      final retriever = HybridRetriever(
        vectorIndex: _index(vectors),
        keywordSearch: keyword,
        vectorWeight: 0.01,
        keywordWeight: 100,
      );

      final results = retriever.search(queryEmbedding: [1, 0], queryText: 'a');

      expect(results.first.chunkId, 'b');
    });

    test('a zero vector weight leaves lexical results alone', () {
      final keyword = _FakeKeywordSearch({
        'a': ['b'],
      });
      final retriever = HybridRetriever(
        vectorIndex: _index(vectors),
        keywordSearch: keyword,
        vectorWeight: 0,
      );

      final results = retriever.search(queryEmbedding: [1, 0], queryText: 'a');

      expect(results.map((result) => result.chunkId), ['b']);
      expect(results.single.vectorRank, isNull);
    });

    test('a zero keyword weight leaves vector results alone', () {
      final keyword = _FakeKeywordSearch({
        'a': ['b'],
      });
      final retriever = HybridRetriever(
        vectorIndex: _index(vectors),
        keywordSearch: keyword,
        keywordWeight: 0,
      );

      final results = retriever.search(queryEmbedding: [1, 0], queryText: 'a');

      expect(results.map((result) => result.chunkId), ['a', 'c', 'b']);
      expect(results.every((result) => result.keywordRank == null), isTrue);
    });

    test('zero weights on both retrievers return nothing', () {
      final keyword = _FakeKeywordSearch({
        'a': ['b'],
      });
      final retriever = HybridRetriever(
        vectorIndex: _index(vectors),
        keywordSearch: keyword,
        vectorWeight: 0,
        keywordWeight: 0,
      );

      expect(retriever.search(queryEmbedding: [1, 0], queryText: 'a'), isEmpty);
    });

    test('rejects a non-positive candidate count', () {
      final retriever = HybridRetriever(vectorIndex: _index(vectors));

      expect(
        () => retriever.search(queryEmbedding: [1, 0], candidates: 0),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('rejects a non-positive limit', () {
      final retriever = HybridRetriever(vectorIndex: _index(vectors));

      expect(
        () => retriever.search(queryEmbedding: [1, 0], limit: 0),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('rejects invalid fusion configuration', () {
      expect(
        () => HybridRetriever(vectorIndex: _index(vectors), vectorWeight: -1),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => HybridRetriever(vectorIndex: _index(vectors), rrfK: 0),
        throwsA(isA<AssertionError>()),
      );
    });
  });
}
