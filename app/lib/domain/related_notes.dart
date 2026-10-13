library;

import 'package:synapse_core/synapse_core.dart';

import '../core/failure.dart';
import '../core/result.dart';
import 'entities.dart';
import 'repositories.dart';

const int relatedNotesSearchDepth = 100;

class RelatedNotes {
  RelatedNotes({
    required this.repository,
    required this.vectorSearch,
    this.limit = 5,
    this.searchDepth = relatedNotesSearchDepth,
  }) : assert(limit > 0, 'limit must be positive'),
       assert(searchDepth > 0, 'searchDepth must be positive');

  final NoteRepository repository;

  final VectorSearch vectorSearch;

  final int limit;

  final int searchDepth;

  Future<Result<List<RelatedNote>>> call(String noteId) async {
    final embeddingsResult = await repository.embeddedChunks();
    if (embeddingsResult.isErr) {
      return Err(embeddingsResult.failureOrNull!);
    }
    final embedded = embeddingsResult.valueOrNull ?? const <Chunk>[];

    final own = <Chunk>[];
    final passageCounts = <String, int>{};
    for (final chunk in embedded) {
      passageCounts.update(
        chunk.noteId,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
      if (chunk.noteId == noteId) own.add(chunk);
    }
    if (own.isEmpty) return const Ok(<RelatedNote>[]);

    final matches = <PassageMatch>[];
    try {
      for (final chunk in own) {
        final vector = chunk.embedding;
        if (vector == null || vector.isEmpty) continue;
        final hits = await vectorSearch.search(
          vector,
          limit: searchDepth,

          minScore: relatedMinScore,
        );
        for (final hit in hits) {
          if (hit.noteId == noteId) continue;
          matches.add(
            PassageMatch(
              fromChunkId: chunk.id,
              toChunkId: hit.chunkId,
              toNoteId: hit.noteId,
              score: hit.score,
            ),
          );
        }
      }
    } on Object catch (error) {
      return Err(StorageFailure('the related notes could not be read: $error'));
    }

    return Ok(
      rankRelatedNotes(
        noteId: noteId,
        matches: matches,
        passageCounts: passageCounts,
        limit: limit,
      ),
    );
  }
}
