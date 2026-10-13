library;

const double nearDuplicateThreshold = 0.9;

const double relatedMinScore = 0.35;

class PassageMatch {
  const PassageMatch({
    required this.fromChunkId,
    required this.toChunkId,
    required this.toNoteId,
    required this.score,
  });

  final String fromChunkId;

  final String toChunkId;

  final String toNoteId;

  final double score;

  @override
  bool operator ==(Object other) =>
      other is PassageMatch &&
      other.fromChunkId == fromChunkId &&
      other.toChunkId == toChunkId &&
      other.toNoteId == toNoteId &&
      other.score == score;

  @override
  int get hashCode => Object.hash(fromChunkId, toChunkId, toNoteId, score);

  @override
  String toString() =>
      'PassageMatch($fromChunkId -> $toChunkId, '
      '${score.toStringAsFixed(4)})';
}

class RelatedNote {
  const RelatedNote({
    required this.noteId,
    required this.score,
    required this.isNearDuplicate,
  });

  final String noteId;

  final double score;

  final bool isNearDuplicate;

  @override
  bool operator ==(Object other) =>
      other is RelatedNote &&
      other.noteId == noteId &&
      other.score == score &&
      other.isNearDuplicate == isNearDuplicate;

  @override
  int get hashCode => Object.hash(noteId, score, isNearDuplicate);

  @override
  String toString() =>
      'RelatedNote($noteId, ${score.toStringAsFixed(4)}'
      '${isNearDuplicate ? ', near-duplicate' : ''})';
}

List<RelatedNote> rankRelatedNotes({
  required String noteId,
  required Iterable<PassageMatch> matches,
  required Map<String, int> passageCounts,
  int limit = 5,
  double minScore = relatedMinScore,
  double duplicateThreshold = nearDuplicateThreshold,
}) {
  if (limit <= 0) {
    throw ArgumentError.value(limit, 'limit', 'must be positive');
  }

  final best = <String, double>{};
  final matchedFrom = <String, Set<String>>{};
  final matchedTo = <String, Set<String>>{};

  for (final match in matches) {
    final other = match.toNoteId;

    if (other == noteId) continue;
    if (match.score < minScore) continue;

    final current = best[other];
    if (current == null || match.score > current) best[other] = match.score;

    if (match.score >= duplicateThreshold) {
      (matchedFrom[other] ??= <String>{}).add(match.fromChunkId);
      (matchedTo[other] ??= <String>{}).add(match.toChunkId);
    }
  }

  final ownCount = passageCounts[noteId] ?? 0;
  final ranked =
      <RelatedNote>[
        for (final entry in best.entries)
          RelatedNote(
            noteId: entry.key,
            score: entry.value,
            isNearDuplicate:
                ownCount > 0 &&
                (passageCounts[entry.key] ?? 0) > 0 &&
                (matchedFrom[entry.key]?.length ?? 0) >= ownCount &&
                (matchedTo[entry.key]?.length ?? 0) >=
                    passageCounts[entry.key]!,
          ),
      ]..sort((a, b) {
        final byScore = b.score.compareTo(a.score);
        return byScore != 0 ? byScore : a.noteId.compareTo(b.noteId);
      });

  return ranked.length <= limit ? ranked : ranked.sublist(0, limit);
}
