library;

class QueryToken {
  const QueryToken(this.text, {this.prefixMatch = false});

  final String text;

  final bool prefixMatch;

  @override
  String toString() => prefixMatch ? '$text*' : text;
}

class QueryTermMark {
  const QueryTermMark({
    required this.term,
    required this.start,
    required this.end,
  });

  final String term;

  final int start;

  final int end;

  @override
  String toString() => 'QueryTermMark($term @$start-$end)';
}

final RegExp _word = RegExp(r'[A-Za-z0-9_]+');

List<QueryToken> queryTokens(String input, {int maxTokens = 16}) {
  if (maxTokens <= 0) {
    throw ArgumentError.value(maxTokens, 'maxTokens', 'must be positive');
  }

  final words = _word
      .allMatches(input)
      .map((match) => match.group(0)!)
      .take(maxTokens)
      .toList(growable: false);

  return [
    for (var i = 0; i < words.length; i++)
      QueryToken(words[i], prefixMatch: i == words.length - 1),
  ];
}

List<QueryTermMark> markQueryTerms({
  required String passage,
  required int passageStart,
  required String query,
  int maxTokens = 16,
}) {
  final tokens = queryTokens(query, maxTokens: maxTokens);
  if (tokens.isEmpty || passage.isEmpty) return const <QueryTermMark>[];

  final found = <QueryTermMark>[];
  final lower = passage.toLowerCase();

  for (final token in tokens) {
    final needle = token.text.toLowerCase();
    if (needle.isEmpty) continue;

    var from = 0;
    while (from < lower.length) {
      final at = lower.indexOf(needle, from);
      if (at < 0) break;
      from = at + 1;

      if (at > 0 && _isWordChar(passage.codeUnitAt(at - 1))) continue;

      final end = at + needle.length;
      final endsWord =
          end == passage.length || !_isWordChar(passage.codeUnitAt(end));
      if (!token.prefixMatch && !endsWord) continue;

      var markEnd = end;
      if (token.prefixMatch) {
        while (markEnd < passage.length &&
            _isWordChar(passage.codeUnitAt(markEnd))) {
          markEnd++;
        }
      }

      found.add(
        QueryTermMark(
          term: passage.substring(at, markEnd),
          start: passageStart + at,
          end: passageStart + markEnd,
        ),
      );
    }
  }

  return _merge(found);
}

List<QueryTermMark> _merge(List<QueryTermMark> marks) {
  if (marks.length < 2) return marks;
  final ordered = [...marks]..sort((a, b) => a.start.compareTo(b.start));

  final merged = <QueryTermMark>[ordered.first];
  for (final mark in ordered.skip(1)) {
    final last = merged.last;
    if (mark.start <= last.end) {
      if (mark.end > last.end) {
        merged[merged.length - 1] = QueryTermMark(
          term: mark.term.length >= last.term.length ? mark.term : last.term,
          start: last.start,
          end: mark.end,
        );
      }
      continue;
    }
    merged.add(mark);
  }
  return merged;
}

bool _isWordChar(int code) =>
    (code >= 0x30 && code <= 0x39) ||
    (code >= 0x41 && code <= 0x5A) ||
    (code >= 0x61 && code <= 0x7A) ||
    code == 0x5F;
