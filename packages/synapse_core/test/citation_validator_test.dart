import 'package:synapse_core/synapse_core.dart';
import 'package:test/test.dart';

void main() {
  group('validateCitations', () {
    test('accepts an answer that only cites retrieved context', () {
      final result = validateCitations(
        cited: ['c1', 'c2'],
        retrieved: ['c1', 'c2', 'c3'],
      );

      expect(result.isGrounded, isTrue);
      expect(result.isAcceptable, isTrue);
      expect(result.valid, {'c1', 'c2'});
      expect(result.unknown, isEmpty);
    });

    test('flags a citation that was never in the context', () {
      final result = validateCitations(
        cited: ['c1', 'hallucinated'],
        retrieved: ['c1', 'c2'],
      );

      expect(result.isGrounded, isFalse);
      expect(result.isAcceptable, isFalse);
      expect(result.unknown, {'hallucinated'});
      expect(result.valid, {'c1'});
    });

    test('treats an uncited answer as unverifiable, not acceptable', () {
      final result = validateCitations(cited: const [], retrieved: ['c1']);

      expect(result.hasCitations, isFalse);
      expect(result.isAcceptable, isFalse);
      expect(result.isGrounded, isTrue);
    });

    test('reports context the answer did not use', () {
      final result = validateCitations(
        cited: ['c1'],
        retrieved: ['c1', 'c2', 'c3'],
      );

      expect(result.uncited, {'c2', 'c3'});
    });

    test('deduplicates repeated citations', () {
      final result = validateCitations(
        cited: ['c1', 'c1', 'c1'],
        retrieved: ['c1'],
      );

      expect(result.valid, {'c1'});
    });

    test('handles an empty context', () {
      final result = validateCitations(cited: ['c1'], retrieved: const []);

      expect(result.isGrounded, isFalse);
      expect(result.unknown, {'c1'});
    });
  });

  group('extractNumericMarkers', () {
    test('finds single markers', () {
      expect(extractNumericMarkers('Coffee spend was high [1].'), [1]);
    });

    test('finds comma-separated markers in one bracket', () {
      expect(extractNumericMarkers('See [2, 3] and [4].'), [2, 3, 4]);
    });

    test('finds a marker in the CJK lenticular brackets a model emits', () {
      expect(extractNumericMarkers('The front door code is 4417【1】.'), [1]);
    });

    test('finds markers in fullwidth brackets and fullwidth digits', () {
      expect(extractNumericMarkers('See 【2, 3】 and ［４］.'), [2, 3, 4]);
      expect(extractNumericMarkers('Only ［１］.'), [1]);
    });

    test('folds a fullwidth comma between markers', () {
      expect(extractNumericMarkers('Both 【２，３】.'), [2, 3]);
    });

    test('ignores a CJK bracket that carries no number', () {
      expect(extractNumericMarkers('This 【note】 is not a citation.'), isEmpty);
    });

    test('ignores non-numeric brackets', () {
      expect(extractNumericMarkers('A [note] and a [link](url).'), isEmpty);
    });

    test('ignores marker zero, which is not a 1-based citation', () {
      expect(extractNumericMarkers('Index [0] is not a citation.'), isEmpty);
    });

    test('returns an empty list when there are no markers', () {
      expect(extractNumericMarkers('No citations here.'), isEmpty);
    });

    test('keeps out-of-range markers for the validator to reject', () {
      final markers = extractNumericMarkers('Bogus [99].');
      final retrieved = ['c1', 'c2'];
      final cited = markers.map((m) => 'c$m');

      final result = validateCitations(cited: cited, retrieved: retrieved);

      expect(markers, [99]);
      expect(result.unknown, {'c99'});
    });
  });
}
