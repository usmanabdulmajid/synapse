library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/fts_query.dart';

void main() {
  group('sanitize', () {
    test('quotes ordinary words so they cannot act as operators', () {
      expect(FtsQuery.sanitize('espresso'), '"espresso"*');
    });

    test('ORs multiple words instead of ANDing them', () {
      expect(FtsQuery.sanitize('espresso grinder'), '"espresso" OR "grinder"*');
    });

    test('strips characters that are FTS operators', () {
      expect(FtsQuery.sanitize('c++'), '"c"*');
      expect(FtsQuery.sanitize('"unclosed quote'), '"unclosed" OR "quote"*');
      expect(FtsQuery.sanitize('(parenthesised)'), '"parenthesised"*');
      expect(FtsQuery.sanitize('a*b'), '"a" OR "b"*');
      expect(FtsQuery.sanitize('title:body'), '"title" OR "body"*');
    });

    test('a bare operator keyword becomes an inert quoted token', () {
      expect(FtsQuery.sanitize('NOT'), '"NOT"*');
    });

    test('returns null when nothing searchable survives', () {
      for (final input in ['', '   ', '!!!', '+++', '"', '()']) {
        expect(
          FtsQuery.sanitize(input),
          isNull,
          reason: 'input "$input" has no searchable token',
        );
      }
    });

    test('keeps at most maxTokens tokens', () {
      final long = List.generate(50, (i) => 'word$i').join(' ');
      final result = FtsQuery.sanitize(long, maxTokens: 3)!;
      expect(result.split(' OR '), hasLength(3));
    });

    test('keeps digits and underscores, which appear in real notes', () {
      expect(FtsQuery.sanitize('error_code_42'), '"error_code_42"*');
    });
  });

  group('fallbackTerm', () {
    test('returns the first word for the LIKE fallback', () {
      expect(FtsQuery.fallbackTerm('c++ parsing'), 'c');
    });

    test('returns null when there is no word', () {
      expect(FtsQuery.fallbackTerm('!!!'), isNull);
    });
  });
}
