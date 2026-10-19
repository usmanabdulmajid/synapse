library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

void main() {
  group('the departure curve', () {
    test('is a true quadratic, not a Bézier', () {
      expect(SynapseMotion.listDeparture.transform(0), 0);
      expect(SynapseMotion.listDeparture.transform(0.5), 0.25);
      expect(SynapseMotion.listDeparture.transform(1), 1);
      expect(SynapseMotion.listDeparture.transform(0.8), closeTo(0.64, 1e-9));
    });

    test('read from the top, its steps only ever get smaller', () {
      const steps = 14;
      final drops = <double>[];
      for (var i = 0; i < steps; i++) {
        drops.add(
          SynapseMotion.listDeparture.transform(1 - i / steps) -
              SynapseMotion.listDeparture.transform(1 - (i + 1) / steps),
        );
      }
      expect(drops.first, greaterThan(0.1));
      for (var i = 1; i < drops.length; i++) {
        expect(
          drops[i],
          lessThan(drops[i - 1]),
          reason: 'step $i is not smaller than step ${i - 1}: $drops',
        );
      }
    });
  });

  group('the motion tokens', () {
    test('the inventory is exactly the published durations', () {
      const expected = <String, int>{
        'highlight': 140,
        'foldReset': 280,
        'actionArea': 240,
        'foldArm': 300,
        'listRemoval': 220,
        'navLabel': 250,
      };
      expect({
        for (final step in SynapseMotion.steps)
          step.name: step.duration.inMilliseconds,
      }, expected);

      expect(SynapseMotion.highlight.inMilliseconds, expected['highlight']);
      expect(SynapseMotion.foldReset.inMilliseconds, expected['foldReset']);
      expect(SynapseMotion.actionArea.inMilliseconds, expected['actionArea']);
      expect(SynapseMotion.foldArm.inMilliseconds, expected['foldArm']);
      expect(SynapseMotion.listRemoval.inMilliseconds, expected['listRemoval']);
      expect(SynapseMotion.navLabel.inMilliseconds, expected['navLabel']);
    });

    test('each duration is inside the range the brief gives', () {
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

      expect(
        SynapseMotion.foldArm.inMilliseconds,
        inInclusiveRange(250, 350),
        reason: 'the arming press left the owner\'s range',
      );

      expect(
        SynapseMotion.navLabel.inMilliseconds,
        inInclusiveRange(200, 300),
        reason: 'the label animation left the brief\'s band',
      );

      expect(
        SynapseMotion.listRemoval.inMilliseconds,
        inInclusiveRange(200, 320),
        reason: 'the removal left the brief\'s dismissal range',
      );
    });

    test('the durations are different lengths, and none is a default', () {
      final durations = SynapseMotion.steps
          .map((step) => step.duration)
          .toSet();
      expect(durations, hasLength(SynapseMotion.steps.length));

      expect(durations, isNot(contains(const Duration(milliseconds: 200))));
      expect(durations, isNot(contains(const Duration(milliseconds: 500))));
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
