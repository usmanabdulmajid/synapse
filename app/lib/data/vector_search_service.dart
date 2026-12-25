library;

import 'package:synapse_core/synapse_core.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';
import 'app_database.dart';

class VectorSearchService implements VectorSearch {
  VectorSearchService({required this.database, required this.providerId});

  final AppDatabase database;

  final String providerId;

  VectorIndex? _index;
  Map<String, EmbeddedChunk> _chunksById = const {};
  int _generation = 0;

  int get size => _index?.length ?? 0;

  Future<void> refresh() async {
    final generation = _generation;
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

    if (generation != _generation) return;
    _index = index;
    _chunksById = byId;
  }

  @override
  void invalidate() {
    _generation++;
    _index = null;
    _chunksById = const {};
  }

  @override
  Future<List<VectorHit>> search(
    List<double> queryVector, {
    int limit = 20,
    double minScore = 0.0,
    Set<String>? noteIds,
  }) async {
    var index = _index;
    if (index == null) {
      await refresh();
      index = _index;
    }
    if (index == null || index.isEmpty) return const <VectorHit>[];

    final allowed = noteIds == null
        ? null
        : {
            for (final entry in _chunksById.values)
              if (noteIds.contains(entry.noteId)) entry.chunkId,
          };
    final scored = index.search(
      queryVector,
      k: limit,
      minScore: minScore,
      ids: allowed,
    );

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
          attachmentId: chunk.attachmentId,
        ),
      );
    }
    return hits;
  }
}
