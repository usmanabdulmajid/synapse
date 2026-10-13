library;

import 'package:synapse_core/synapse_core.dart';

abstract final class FtsQuery {
  static String? sanitize(String input, {int maxTokens = 16}) {
    final tokens = queryTokens(input, maxTokens: maxTokens);
    if (tokens.isEmpty) return null;

    final buffer = StringBuffer();
    for (var i = 0; i < tokens.length; i++) {
      if (i > 0) buffer.write(' OR ');
      final token = tokens[i];
      buffer.write(token.prefixMatch ? '"${token.text}"*' : '"${token.text}"');
    }
    return buffer.toString();
  }

  static String? fallbackTerm(String input) =>
      queryTokens(input, maxTokens: 1).firstOrNull?.text;
}
