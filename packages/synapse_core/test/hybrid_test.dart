import 'package:synapse_core/synapse_core.dart';
import 'package:test/test.dart';

void main() {
  group('reciprocalRankFusion', () {
    test('returns an empty list when given no rankings', () {
      expect(reciprocalRankFusion(const []), isEmpty);
    });

    test('preserves the order of a single ranking', () {
      final fused = reciprocalRankFusion([
        ['a', 'b', 'c'],
      ]);

      expect(fused.map((r) => r.id), ['a', 'b', 'c']);
    });

    test('scores decay with rank', () {
      final fused = reciprocalRankFusion([
        ['a', 'b'],
      ]);

      expect(fused[0].score, greaterThan(fused[1].score));
    });

    test('an id found by both retrievers outranks one found by only one', () {
      final fused = reciprocalRankFusion([
        ['vector-only', 'shared'],
        ['shared', 'keyword-only'],
      ]);

      expect(fused.first.id, 'shared');
    });

    test('merges ids that appear in only one ranking', () {
      final fused = reciprocalRankFusion([
        ['a'],
        ['b'],
      ]);

      expect(fused.map((r) => r.id).toSet(), {'a', 'b'});
    });

    test('weights bias the fused result', () {
      final rankings = [
        ['a', 'b'],
        ['b', 'a'],
      ];

      expect(reciprocalRankFusion(rankings).first.id, 'a');

      final weighted = reciprocalRankFusion(rankings, weights: [0.1, 10]);
      expect(weighted.first.id, 'b');
    });

    test('counts a duplicated id only once per ranking', () {
      final duplicated = reciprocalRankFusion([
        ['a', 'a', 'a'],
      ]);
      final single = reciprocalRankFusion([
        ['a'],
      ]);

      expect(duplicated, hasLength(1));
      expect(duplicated.first.score, closeTo(single.first.score, 1e-12));
    });

    test('a duplicated id does not consume the next id’s rank', () {
      final fused = reciprocalRankFusion([
        ['a', 'a', 'b'],
      ]);
      final b = fused.firstWhere((result) => result.id == 'b');

      expect(b.score, closeTo(1 / (60 + 2), 1e-12));
    });

    test('a zero weight contributes no candidates', () {
      final fused = reciprocalRankFusion(
        [
          ['vector'],
          ['keyword'],
        ],
        weights: [1, 0],
      );

      expect(fused.map((result) => result.id), ['vector']);
    });

    test('all zero weights return no candidates', () {
      expect(
        reciprocalRankFusion(
          [
            ['a'],
            ['b'],
          ],
          weights: [0, 0],
        ),
        isEmpty,
      );
    });

    test('respects the limit', () {
      final fused = reciprocalRankFusion([
        ['a', 'b', 'c', 'd'],
      ], limit: 2);

      expect(fused.map((r) => r.id), ['a', 'b']);
    });

    test('breaks score ties on id', () {
      final fused = reciprocalRankFusion([
        ['zebra'],
        ['alpha'],
      ]);

      expect(fused.map((r) => r.id), ['alpha', 'zebra']);
    });

    test('rejects a non-positive k', () {
      expect(
        () => reciprocalRankFusion([
          ['a'],
        ], k: 0),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('rejects a weights list of the wrong length', () {
      expect(
        () => reciprocalRankFusion(
          [
            ['a'],
            ['b'],
          ],
          weights: [1.0],
        ),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message.toString(),
            'message',
            contains('weights'),
          ),
        ),
      );
    });

    test('rejects a non-positive limit', () {
      expect(
        () => reciprocalRankFusion([
          ['a'],
        ], limit: 0),
        throwsA(isA<ArgumentError>()),
      );
    });
  });
}
