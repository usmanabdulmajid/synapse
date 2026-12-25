library;

import 'package:synapse_core/synapse_core.dart';

import '../core/failure_exception.dart';
import 'entities.dart';
import 'repositories.dart';

class PassageSearch {
  PassageSearch({
    required this.repository,
    required this.vectorSearch,
    required this.embedder,
    this.limit = 8,
  }) : assert(limit > 0, 'limit must be positive');

  final NoteRepository repository;

  final VectorSearch vectorSearch;

  final EmbeddingProvider embedder;

  final int limit;

  Future<List<RetrievedPassage>> call(
    String query, {
    Set<String>? noteIds,
    int? limit,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const <RetrievedPassage>[];

    final take = limit ?? this.limit;
    if (take <= 0) {
      throw ArgumentError.value(take, 'limit', 'must be positive');
    }

    final keywordResult = await repository.searchKeyword(
      trimmed,
      limit: take,
      noteIds: noteIds,
    );
    if (keywordResult.isErr) {
      throw FailureException(keywordResult.failureOrNull!);
    }

    var keywordHits = keywordResult.valueOrNull ?? const <RetrievedPassage>[];

    var vectorHits = const <RetrievedPassage>[];
    final embedding = await embedder.embedOne(trimmed);
    if (embedding.isOk) {
      final vector = embedding.valueOrNull;
      if (vector != null && vector.isNotEmpty) {
        final hits = await vectorSearch.search(
          vector,
          limit: take,
          noteIds: noteIds,
        );
        vectorHits = [
          for (final hit in hits)
            RetrievedPassage(
              chunkId: hit.chunkId,
              noteId: hit.noteId,
              text: hit.text,
              start: hit.start,
              end: hit.end,
              score: hit.score,
              vectorRank: hit.rank,
              attachmentId: hit.attachmentId,
            ),
        ];
      }
    }

    if (noteIds != null) {
      keywordHits = _withinScope(keywordHits, noteIds, keyword: true);
      vectorHits = _withinScope(vectorHits, noteIds, keyword: false);
    }

    if (keywordHits.isEmpty) return vectorHits.take(take).toList();

    if (vectorHits.isEmpty) return keywordHits.take(take).toList();

    final byId = <String, RetrievedPassage>{
      for (final hit in keywordHits) hit.chunkId: hit,
      for (final hit in vectorHits) hit.chunkId: hit,
    };
    final fused = reciprocalRankFusion([
      [for (final hit in keywordHits) hit.chunkId],
      [for (final hit in vectorHits) hit.chunkId],
    ], limit: take);

    final keywordRank = <String, int>{
      for (final hit in keywordHits) hit.chunkId: hit.keywordRank ?? 0,
    };
    final vectorRank = <String, int>{
      for (final hit in vectorHits) hit.chunkId: hit.vectorRank ?? 0,
    };

    return [
      for (final scored in fused)
        if (byId[scored.id] case final hit?)
          RetrievedPassage(
            chunkId: hit.chunkId,
            noteId: hit.noteId,
            text: hit.text,
            start: hit.start,
            end: hit.end,
            score: scored.score,
            attachmentId: hit.attachmentId,
            vectorRank: vectorRank[hit.chunkId] == 0
                ? null
                : vectorRank[hit.chunkId],
            keywordRank: keywordRank[hit.chunkId] == 0
                ? null
                : keywordRank[hit.chunkId],
          ),
    ];
  }

  List<RetrievedPassage> _withinScope(
    List<RetrievedPassage> hits,
    Set<String> noteIds, {
    required bool keyword,
  }) {
    final kept = <RetrievedPassage>[];
    for (final hit in hits) {
      if (!noteIds.contains(hit.noteId)) continue;
      kept.add(
        RetrievedPassage(
          chunkId: hit.chunkId,
          noteId: hit.noteId,
          text: hit.text,
          start: hit.start,
          end: hit.end,
          score: hit.score,
          attachmentId: hit.attachmentId,
          vectorRank: keyword ? hit.vectorRank : kept.length + 1,
          keywordRank: keyword ? kept.length + 1 : hit.keywordRank,
        ),
      );
    }
    return kept;
  }
}
