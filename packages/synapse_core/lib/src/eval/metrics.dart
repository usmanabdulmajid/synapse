library;

double precisionAtK(List<String> ranked, Set<String> relevant, int k) {
  _requirePositiveK(k);
  if (k == 0 || ranked.isEmpty) return 0;
  final topK = ranked.take(k);
  final hits = topK.where(relevant.contains).length;
  return hits / k;
}

double recallAtK(List<String> ranked, Set<String> relevant, int k) {
  _requirePositiveK(k);
  if (relevant.isEmpty) return 1;
  final topK = ranked.take(k).toSet();
  final hits = topK.intersection(relevant).length;
  return hits / relevant.length;
}

double reciprocalRank(List<String> ranked, Set<String> relevant) {
  for (var i = 0; i < ranked.length; i++) {
    if (relevant.contains(ranked[i])) return 1 / (i + 1);
  }
  return 0;
}

double meanReciprocalRank(
  Iterable<List<String>> rankings,
  Iterable<Set<String>> relevantSets,
) {
  final pairs = _pairUp(rankings, relevantSets);
  if (pairs.isEmpty) return 0;
  var total = 0.0;
  for (final pair in pairs) {
    total += reciprocalRank(pair.$1, pair.$2);
  }
  return total / pairs.length;
}

class EvalQuery {
  EvalQuery({required this.query, required Set<String> relevantIds})
    : relevantIds = Set<String>.unmodifiable(relevantIds);

  final String query;

  final Set<String> relevantIds;
}

class QueryOutcome {
  const QueryOutcome({
    required this.query,
    required this.retrieved,
    required this.recall,
    required this.reciprocalRank,
  });

  final EvalQuery query;

  final List<String> retrieved;

  final double recall;

  final double reciprocalRank;

  bool get hasHit => reciprocalRank > 0;

  @override
  String toString() =>
      '"${query.query}" recall=${recall.toStringAsFixed(2)} '
      'rr=${reciprocalRank.toStringAsFixed(2)}';
}

class RetrievalEvaluation {
  const RetrievalEvaluation({required this.k, required this.outcomes});

  final int k;

  final List<QueryOutcome> outcomes;

  double get meanRecall => _mean(outcomes.map((o) => o.recall));

  double get mrr => _mean(outcomes.map((o) => o.reciprocalRank));

  List<QueryOutcome> get misses =>
      outcomes.where((o) => !o.hasHit).toList(growable: false);

  @override
  String toString() =>
      'RetrievalEvaluation(k=$k, queries=${outcomes.length}, '
      'recall@$k=${meanRecall.toStringAsFixed(3)}, '
      'mrr=${mrr.toStringAsFixed(3)})';
}

RetrievalEvaluation evaluateRetrieval({
  required List<EvalQuery> queries,
  required List<String> Function(String query) retrieve,
  int k = 5,
}) {
  if (queries.isEmpty) {
    throw ArgumentError.value(queries, 'queries', 'must not be empty');
  }
  _requirePositiveK(k);

  final outcomes = <QueryOutcome>[];
  for (final query in queries) {
    if (query.relevantIds.isEmpty) {
      throw ArgumentError(
        'Query "${query.query}" has no relevant ids; label it or remove it.',
      );
    }
    final retrieved = retrieve(query.query);
    outcomes.add(
      QueryOutcome(
        query: query,
        retrieved: retrieved,
        recall: recallAtK(retrieved, query.relevantIds, k),
        reciprocalRank: reciprocalRank(retrieved, query.relevantIds),
      ),
    );
  }

  return RetrievalEvaluation(k: k, outcomes: outcomes);
}

double _mean(Iterable<double> values) {
  var total = 0.0;
  var count = 0;
  for (final value in values) {
    total += value;
    count++;
  }
  return count == 0 ? 0 : total / count;
}

void _requirePositiveK(int k) {
  if (k <= 0) throw ArgumentError.value(k, 'k', 'must be positive');
}

List<(List<String>, Set<String>)> _pairUp(
  Iterable<List<String>> rankings,
  Iterable<Set<String>> relevantSets,
) {
  final left = rankings.toList(growable: false);
  final right = relevantSets.toList(growable: false);
  if (left.length != right.length) {
    throw ArgumentError(
      'Expected ${left.length} relevant sets, got ${right.length}.',
    );
  }
  return List<(List<String>, Set<String>)>.generate(
    left.length,
    (i) => (left[i], right[i]),
    growable: false,
  );
}
