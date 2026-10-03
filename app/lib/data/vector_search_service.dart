library;

import 'package:recall_core/recall_core.dart';

import 'app_database.dart';

class VectorHit {
  const VectorHit({
    required this.chunkId,
    required this.noteId,
    required this.text,
    required this.start,
    required this.end,
    required this.score,
    required this.rank,
  });

  final String chunkId;

  final String noteId;

  final String text;

  final int start;

  final int end;

  final double score;

  final int rank;
}

class VectorSearchService {
  VectorSearchService({required this.database, required this.providerId});

  final AppDatabase database;

  final String providerId;

  VectorIndex? _index;
  Map<String, EmbeddedChunk> _chunksById = const {};

  int get size => _index?.length ?? 0;

  Future<void> refresh() async {
    final rows = await database.embeddedChunksFor(providerId);
    final index = VectorIndex();
    final byId = <String, EmbeddedChunk>{};

    for (final row in rows) {
      if (row.vector.isEmpty) continue;
      try {
        index.upsert(row.chunkId, row.vector);
      } on ArgumentError {
        continue;
      }
      byId[row.chunkId] = row;
    }

    _index = index;
    _chunksById = byId;
  }

  void invalidate() {
    _index = null;
    _chunksById = const {};
  }

  Future<List<VectorHit>> search(
    List<double> queryVector, {
    int limit = 20,
    double minScore = 0.0,
  }) async {
    var index = _index;
    if (index == null) {
      await refresh();
      index = _index;
    }
    if (index == null || index.isEmpty) return const <VectorHit>[];

    final scored = index.search(queryVector, k: limit, minScore: minScore);

    final hits = <VectorHit>[];
    for (var i = 0; i < scored.length; i++) {
      final chunk = _chunksById[scored[i].id];
      if (chunk == null) continue;
      hits.add(
        VectorHit(
          chunkId: chunk.chunkId,
          noteId: chunk.noteId,
          text: chunk.text,
          start: chunk.start,
          end: chunk.end,
          score: scored[i].score,
          rank: i + 1,
        ),
      );
    }
    return hits;
  }
}
