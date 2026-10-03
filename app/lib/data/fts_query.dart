abstract final class FtsQuery {
  static final RegExp _token = RegExp(r'[A-Za-z0-9_]+');

  static String? sanitize(String input, {int maxTokens = 16}) {
    final tokens = _token
        .allMatches(input)
        .map((m) => m.group(0)!)
        .where((t) => t.isNotEmpty)
        .take(maxTokens)
        .toList();
    if (tokens.isEmpty) return null;

    final buffer = StringBuffer();
    for (var i = 0; i < tokens.length; i++) {
      if (i > 0) buffer.write(' OR ');
      final isLast = i == tokens.length - 1;
      buffer.write(isLast ? '"${tokens[i]}"*' : '"${tokens[i]}"');
    }
    return buffer.toString();
  }

  static String? fallbackTerm(String input) =>
      _token.firstMatch(input)?.group(0);
}
