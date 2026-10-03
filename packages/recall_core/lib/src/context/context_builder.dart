library;

class ContextCandidate {
  const ContextCandidate({
    required this.chunkId,
    required this.noteId,
    required this.text,
  });

  final String chunkId;

  final String noteId;

  final String text;
}

class ContextPassage {
  const ContextPassage({
    required this.marker,
    required this.chunkId,
    required this.noteId,
    required this.text,
    required this.tokenEstimate,
  });

  final int marker;

  final String chunkId;

  final String noteId;

  final String text;

  final int tokenEstimate;

  @override
  String toString() =>
      'ContextPassage([$marker] $chunkId, ~$tokenEstimate tokens)';
}

class BuiltContext {
  const BuiltContext({
    required this.passages,
    required this.text,
    required this.tokenEstimate,
    required this.droppedChunkIds,
  });

  final List<ContextPassage> passages;

  final String text;

  final int tokenEstimate;

  final List<String> droppedChunkIds;

  bool get isEmpty => passages.isEmpty;

  List<String> get chunkIds => <String>[
    for (final passage in passages) passage.chunkId,
  ];

  String? chunkIdForMarker(int marker) {
    for (final passage in passages) {
      if (passage.marker == marker) return passage.chunkId;
    }
    return null;
  }

  Set<String> citedChunkIds(Iterable<int> markers) => <String>{
    for (final marker in markers)
      chunkIdForMarker(marker) ?? 'unresolved-marker-$marker',
  };
}

class ContextBuilder {
  const ContextBuilder({this.tokenBudget = 2000, this.charsPerToken = 4})
    : assert(tokenBudget > 0, 'tokenBudget must be positive'),
      assert(charsPerToken > 0, 'charsPerToken must be positive');

  final int tokenBudget;

  final int charsPerToken;

  int estimateTokens(String text) => (text.length / charsPerToken).ceil();

  BuiltContext build(List<ContextCandidate> candidates) {
    final passages = <ContextPassage>[];
    final dropped = <String>[];
    var used = 0;

    for (final candidate in candidates) {
      final cost = estimateTokens(candidate.text);
      if (used + cost > tokenBudget) {
        dropped.add(candidate.chunkId);
        continue;
      }
      used += cost;
      passages.add(
        ContextPassage(
          marker: passages.length + 1,
          chunkId: candidate.chunkId,
          noteId: candidate.noteId,
          text: candidate.text,
          tokenEstimate: cost,
        ),
      );
    }

    return BuiltContext(
      passages: passages,
      text: _render(passages),
      tokenEstimate: used,
      droppedChunkIds: dropped,
    );
  }

  String _render(List<ContextPassage> passages) => passages
      .map((passage) => '[${passage.marker}] ${passage.text}')
      .join('\n\n');
}
