library;

import 'vector_index.dart';

List<ScoredId> reciprocalRankFusion(
  List<List<String>> rankings, {
  List<double>? weights,
  int k = 60,
  int? limit,
}) {
  if (k <= 0) {
    throw ArgumentError.value(k, 'k', 'must be positive');
  }
  if (weights != null && weights.length != rankings.length) {
    throw ArgumentError(
      'Expected ${rankings.length} weights, got ${weights.length}.',
    );
  }
  if (limit != null && limit <= 0) {
    throw ArgumentError.value(limit, 'limit', 'must be positive');
  }

  final scores = <String, double>{};
  for (var listIndex = 0; listIndex < rankings.length; listIndex++) {
    final weight = weights == null ? 1.0 : weights[listIndex];
    final seen = <String>{};
    final ranking = rankings[listIndex];

    for (var position = 0; position < ranking.length; position++) {
      final id = ranking[position];
      if (!seen.add(id)) continue;
      scores[id] = (scores[id] ?? 0) + weight / (k + position + 1);
    }
  }

  final fused =
      scores.entries
          .map((entry) => ScoredId(entry.key, entry.value))
          .toList(growable: false)
        ..sort((a, b) {
          final byScore = b.score.compareTo(a.score);
          return byScore != 0 ? byScore : a.id.compareTo(b.id);
        });

  if (limit == null || fused.length <= limit) return fused;
  return fused.sublist(0, limit);
}
