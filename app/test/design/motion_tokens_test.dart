library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

void main() {
  group('the motion tokens', () {
    test('the inventory is exactly the published durations', () {
      const expected = <String, int>{
        'highlight': 140,
        'foldReset': 280,
        'actionArea': 240,
      };
      expect({
        for (final step in SynapseMotion.steps)
          step.name: step.duration.inMilliseconds,
      }, expected);

      expect(SynapseMotion.highlight.inMilliseconds, expected['highlight']);
      expect(SynapseMotion.foldReset.inMilliseconds, expected['foldReset']);
      expect(SynapseMotion.actionArea.inMilliseconds, expected['actionArea']);
    });

    test('each duration is inside the range the 0004 brief gives', () {
      expect(
        SynapseMotion.highlight.inMilliseconds,
        inInclusiveRange(100, 180),
        reason: 'the highlight left the brief\'s range',
      );
      expect(
        SynapseMotion.foldReset.inMilliseconds,
        inInclusiveRange(220, 350),
        reason: 'the fold reset left the brief\'s range',
      );
      expect(
        SynapseMotion.actionArea.inMilliseconds,
        inInclusiveRange(200, 320),
        reason: 'the action area left the brief\'s range',
      );
    });

    test('the three are different lengths, and none is a default', () {
      final durations = SynapseMotion.steps
          .map((step) => step.duration)
          .toSet();
      expect(durations, hasLength(SynapseMotion.steps.length));

      expect(durations, isNot(contains(const Duration(milliseconds: 200))));
      for (final step in SynapseMotion.steps) {
        expect(
          step.duration,
          greaterThan(Duration.zero),
          reason: '${step.name} would not animate at all',
        );
      }
    });
  });
}
