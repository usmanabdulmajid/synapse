library;

import 'package:synapse_core/synapse_core.dart';
import 'package:test/test.dart';

const passage = 'The spare key is under the third flowerpot.';

const fragmentPassage = 'The keys are in the keyring.';

void main() {
  group('queryTokens', () {
    test('keeps the words and drops everything that is punctuation', () {
      final tokens = queryTokens('c++ (notes)');

      expect(tokens.map((t) => t.text), ['c', 'notes']);
    });

    test('marks only the final token as a prefix match', () {
      final tokens = queryTokens('front door code');

      expect(tokens.map((t) => t.text), ['front', 'door', 'code']);
      expect(tokens.map((t) => t.prefixMatch), [false, false, true]);
    });

    test('a single token is both the first and the last', () {
      final tokens = queryTokens('flowerpot');

      expect(tokens.single.text, 'flowerpot');
      expect(tokens.single.prefixMatch, isTrue);
    });

    test('returns nothing for input with no words in it', () {
      expect(queryTokens('   -- ++ '), isEmpty);
    });

    test('caps how many tokens are searched for', () {
      final tokens = queryTokens('a b c d e f', maxTokens: 3);

      expect(tokens.map((t) => t.text), ['a', 'b', 'c']);
      expect(tokens.last.prefixMatch, isTrue);
    });
  });

  group('markQueryTerms', () {
    List<String> marked(List<QueryTermMark> marks) => [
      for (final mark in marks) '${mark.start}-${mark.end}:${mark.term}',
    ];

    test('marks every query term present, in note-body coordinates', () {
      final marks = markQueryTerms(
        passage: passage,
        passageStart: 20,
        query: 'spare flowerpot',
      );

      expect(marked(marks), ['24-29:spare', '53-62:flowerpot']);
    });

    test('is case-insensitive and keeps the passage spelling', () {
      final marks = markQueryTerms(
        passage: passage,
        passageStart: 20,
        query: 'FLOWERPOT',
      );

      expect(marked(marks), ['53-62:flowerpot']);
    });

    test('a leading term that occurs twice is marked twice', () {
      final marks = markQueryTerms(
        passage: passage,
        passageStart: 20,
        query: 'spare the',
      );

      expect(marked(marks), ['20-23:The', '24-29:spare', '43-46:the']);
    });

    test('a non-final term marks a whole word, never a fragment', () {
      final marks = markQueryTerms(
        passage: fragmentPassage,
        passageStart: 0,
        query: 'key drivetrain',
      );

      expect(marks, isEmpty);
    });

    test('a trailing prefix token marks the words it opens', () {
      final marks = markQueryTerms(
        passage: fragmentPassage,
        passageStart: 0,
        query: 'key',
      );

      expect(marked(marks), ['4-8:keys', '20-27:keyring']);
    });

    test('a trailing prefix token marks the whole word it completes', () {
      final marks = markQueryTerms(
        passage: passage,
        passageStart: 20,
        query: 'flowerpo',
      );

      expect(marked(marks), ['53-62:flowerpot']);
    });

    test('overlapping marks are merged and ordered, once each', () {
      final marks = markQueryTerms(
        passage: passage,
        passageStart: 20,
        query: 'flowerpot flower',
      );

      expect(marked(marks), ['53-62:flowerpot']);
    });

    test('returns nothing when the passage holds none of the query', () {
      final marks = markQueryTerms(
        passage: passage,
        passageStart: 20,
        query: 'drivetrain',
      );

      expect(marks, isEmpty);
    });

    test('a blank query marks nothing', () {
      expect(
        markQueryTerms(passage: passage, passageStart: 20, query: '  '),
        isEmpty,
      );
    });

    test('the mark and the passage agree about where the term is', () {
      const query = 'flowerpot';
      final marks = markQueryTerms(
        passage: passage,
        passageStart: 20,
        query: query,
      );

      final mark = marks.single;
      expect(passage.substring(mark.start - 20, mark.end - 20), query);
    });
  });
}
