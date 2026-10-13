import 'package:synapse_core/synapse_core.dart';
import 'package:test/test.dart';

void main() {
  group('cosineSimilarity', () {
    test('scores identical vectors as 1', () {
      expect(cosineSimilarity([1, 2, 3], [1, 2, 3]), closeTo(1.0, 1e-12));
    });

    test('scores orthogonal vectors as 0', () {
      expect(cosineSimilarity([1, 0], [0, 1]), closeTo(0.0, 1e-12));
    });

    test('scores opposite vectors as -1', () {
      expect(cosineSimilarity([1, 2], [-1, -2]), closeTo(-1.0, 1e-12));
    });

    test('is scale invariant, which is why we normalise', () {
      final a = cosineSimilarity([1, 2, 3], [4, 5, 6]);
      final b = cosineSimilarity([10, 20, 30], [0.4, 0.5, 0.6]);

      expect(a, closeTo(b, 1e-12));
    });

    test('returns 0 rather than NaN for a zero vector', () {
      final score = cosineSimilarity([0, 0, 0], [1, 2, 3]);

      expect(score, 0.0);
      expect(score.isNaN, isFalse);
    });

    test('throws when vector lengths differ', () {
      expect(
        () => cosineSimilarity([1, 2, 3], [1, 2]),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message.toString(),
            'message',
            contains('length mismatch'),
          ),
        ),
      );
    });
  });

  group('dotProduct', () {
    test('computes the sum of element-wise products', () {
      expect(dotProduct([1, 2, 3], [4, 5, 6]), 32.0);
    });

    test('is zero when either vector is zero', () {
      expect(dotProduct([0, 0], [7, 9]), 0.0);
    });

    test('throws when vector lengths differ', () {
      expect(() => dotProduct([1], [1, 2]), throwsA(isA<ArgumentError>()));
    });
  });

  group('magnitude', () {
    test('is the euclidean norm', () {
      expect(magnitude([3, 4]), closeTo(5.0, 1e-12));
    });

    test('is zero for a zero vector', () {
      expect(magnitude([0, 0, 0]), 0.0);
    });
  });

  group('normalized', () {
    test('returns a unit-length vector', () {
      expect(magnitude(normalized([3, 4])), closeTo(1.0, 1e-12));
    });

    test('preserves direction', () {
      final unit = normalized([2, 0, 0]);

      expect(unit[0], closeTo(1.0, 1e-12));
      expect(unit[1], closeTo(0.0, 1e-12));
    });

    test('returns a zero vector unchanged instead of dividing by zero', () {
      final unit = normalized([0, 0, 0]);

      expect(unit, everyElement(0.0));
      expect(unit.length, 3);
    });

    test('normalised vectors compare by dot product', () {
      final a = normalized([1, 2, 3]);
      final b = normalized([4, 5, 6]);

      expect(
        dotProduct(a, b),
        closeTo(cosineSimilarity([1, 2, 3], [4, 5, 6]), 1e-12),
      );
    });
  });
}
