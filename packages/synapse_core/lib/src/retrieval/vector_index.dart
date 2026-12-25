library;

import 'similarity.dart';

class ScoredId {
  const ScoredId(this.id, this.score);

  final String id;

  final double score;

  @override
  String toString() => 'ScoredId($id, ${score.toStringAsFixed(4)})';

  @override
  bool operator ==(Object other) =>
      other is ScoredId && other.id == id && other.score == score;

  @override
  int get hashCode => Object.hash(id, score);
}

class VectorIndex {
  final Map<String, List<double>> _vectors = <String, List<double>>{};
  int? _dimensions;

  int get length => _vectors.length;

  bool get isEmpty => _vectors.isEmpty;

  int? get dimensions => _dimensions;

  Iterable<String> get ids => _vectors.keys;

  void upsert(String id, List<double> vector) {
    if (vector.isEmpty) {
      throw ArgumentError.value(vector, 'vector', 'must not be empty');
    }
    final expected = _dimensions;
    if (expected == null) {
      _dimensions = vector.length;
    } else if (vector.length != expected) {
      throw ArgumentError(
        'Vector for "$id" has ${vector.length} dimensions, '
        'but the index holds $expected-dimensional vectors.',
      );
    }
    _vectors[id] = normalized(vector);
  }

  bool remove(String id) => _vectors.remove(id) != null;

  void clear() {
    _vectors.clear();
    _dimensions = null;
  }

  List<ScoredId> search(
    List<double> query, {
    int k = 10,
    double minScore = double.negativeInfinity,
    Set<String>? ids,
  }) {
    if (k <= 0) {
      throw ArgumentError.value(k, 'k', 'must be positive');
    }
    final expected = _dimensions;
    if (expected == null || _vectors.isEmpty) return const <ScoredId>[];
    if (query.length != expected) {
      throw ArgumentError(
        'Query has ${query.length} dimensions, '
        'but the index holds $expected-dimensional vectors.',
      );
    }

    final normalisedQuery = normalized(query);
    final scored = <ScoredId>[];
    for (final entry in _vectors.entries) {
      if (ids != null && !ids.contains(entry.key)) continue;
      final score = dotProduct(normalisedQuery, entry.value);
      if (score < minScore) continue;
      scored.add(ScoredId(entry.key, score));
    }

    scored.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : a.id.compareTo(b.id);
    });

    return scored.length <= k ? scored : scored.sublist(0, k);
  }
}
