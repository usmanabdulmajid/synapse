library;

import 'hybrid.dart';
import 'vector_index.dart';

abstract interface class KeywordSearch {
  List<String> search(String query, {int limit = 10});
}

class RetrievedChunk {
  const RetrievedChunk({
    required this.chunkId,
    required this.score,
    this.vectorRank,
    this.keywordRank,
  });

  final String chunkId;

  final double score;

  final int? vectorRank;

  final int? keywordRank;

  bool get matchedBoth => vectorRank != null && keywordRank != null;

  @override
  String toString() =>
      'RetrievedChunk($chunkId, '
      'score=${score.toStringAsFixed(4)}, '
      'vector=${vectorRank ?? "-"}, keyword=${keywordRank ?? "-"})';
}

class HybridRetriever {
  HybridRetriever({
    required this.vectorIndex,
    this.keywordSearch,
    this.vectorWeight = 1,
    this.keywordWeight = 1,
    this.rrfK = 60,
  }) : assert(vectorWeight >= 0, 'vectorWeight must not be negative'),
       assert(keywordWeight >= 0, 'keywordWeight must not be negative'),
       assert(rrfK > 0, 'rrfK must be positive');

  final VectorIndex vectorIndex;

  final KeywordSearch? keywordSearch;

  final double vectorWeight;

  final double keywordWeight;

  final int rrfK;

  List<RetrievedChunk> search({
    required List<double> queryEmbedding,
    String? queryText,
    int candidates = 20,
    int limit = 8,
  }) {
    if (candidates <= 0) {
      throw ArgumentError.value(candidates, 'candidates', 'must be positive');
    }
    if (limit <= 0) {
      throw ArgumentError.value(limit, 'limit', 'must be positive');
    }

    final vectorHits = vectorWeight == 0
        ? const <ScoredId>[]
        : vectorIndex.search(queryEmbedding, k: candidates);
    final vectorIds = <String>[for (final hit in vectorHits) hit.id];
    final vectorRanks = _ranks(vectorIds);

    final lexical = keywordSearch;
    final keywordIds = <String>[];
    if (keywordWeight != 0 &&
        lexical != null &&
        queryText != null &&
        queryText.trim().isNotEmpty) {
      keywordIds.addAll(lexical.search(queryText, limit: candidates));
    }
    final keywordRanks = _ranks(keywordIds);

    if (keywordIds.isEmpty) {
      return <RetrievedChunk>[
        for (final hit in vectorHits.take(limit))
          RetrievedChunk(
            chunkId: hit.id,
            score: hit.score,
            vectorRank: vectorRanks[hit.id],
          ),
      ];
    }

    if (vectorIds.isEmpty) {
      final fused = reciprocalRankFusion(
        <List<String>>[keywordIds],
        weights: <double>[keywordWeight],
        k: rrfK,
        limit: limit,
      );
      return <RetrievedChunk>[
        for (final hit in fused)
          RetrievedChunk(
            chunkId: hit.id,
            score: hit.score,
            keywordRank: keywordRanks[hit.id],
          ),
      ];
    }

    final fused = reciprocalRankFusion(
      <List<String>>[vectorIds, keywordIds],
      weights: <double>[vectorWeight, keywordWeight],
      k: rrfK,
      limit: limit,
    );

    return <RetrievedChunk>[
      for (final hit in fused)
        RetrievedChunk(
          chunkId: hit.id,
          score: hit.score,
          vectorRank: vectorRanks[hit.id],
          keywordRank: keywordRanks[hit.id],
        ),
    ];
  }

  static Map<String, int> _ranks(List<String> ids) {
    final ranks = <String, int>{};
    for (final id in ids) {
      ranks.putIfAbsent(id, () => ranks.length + 1);
    }
    return ranks;
  }
}
