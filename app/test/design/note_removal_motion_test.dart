library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

class MotionHarness {
  MotionHarness(this.tester);

  final WidgetTester tester;
  late StateSetter _rebuild;
  late List<String> items;

  Future<void> pump(List<String> initial) async {
    items = initial;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              _rebuild = setState;
              return AnimatedItemList<String>(
                items: items,
                idOf: (item) => item,
                itemBuilder: (context, item, animation) =>
                    SizedBox(height: 100, child: Text('card $item')),
                empty: const Text('EMPTY'),
              );
            },
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> give(List<String> next) async {
    _rebuild(() => items = next);
    await tester.pump();
  }

  double? top(String item) {
    final finder = find.text('card $item');
    if (finder.evaluate().isEmpty) return null;
    return tester.getTopLeft(finder).dy;
  }
}

double? _delta(MotionHarness harness, String following, double? previous) {
  final now = harness.top(following);
  if (now == null || previous == null) return null;
  return previous - now;
}

void main() {
  testWidgets('the first frame of the departure already moves the next card', (
    tester,
  ) async {
    final harness = MotionHarness(tester)..pump;
    await harness.pump(const ['a', 'b', 'c']);
    final start = harness.top('b');
    expect(start, 100);

    await harness.give(const ['b', 'c']);

    await tester.pump(const Duration(milliseconds: 16));
    final first = _delta(harness, 'b', start);

    expect(
      first,
      isNotNull,
      reason: 'the following card was not drawn at all on the first frame',
    );
    expect(
      first!,
      greaterThan(2),
      reason:
          'the following card moved only ${first.toStringAsFixed(2)} px in the '
          'first 16 ms — the outgoing card is holding the space, which is the '
          'pause that reads as a jitter',
    );
  });

  testWidgets('the movement decelerates and never surges', (tester) async {
    final harness = MotionHarness(tester);
    await harness.pump(const ['a', 'b', 'c']);
    var previous = harness.top('b');
    final deltas = <double>[];
    await harness.give(const ['b', 'c']);
    for (var frame = 0; frame < 15; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      final now = harness.top('b');
      if (now == null) break;
      deltas.add(previous! - now);
      previous = now;
    }

    expect(deltas, isNotEmpty);

    for (var i = 1; i < deltas.length; i++) {
      expect(
        deltas[i],
        lessThanOrEqualTo(deltas[i - 1] + 0.75),
        reason:
            'movement surged at frame $i: '
            '${deltas.map((d) => d.toStringAsFixed(1)).join(', ')}',
      );
    }

    var peak = 0;
    for (var i = 1; i < deltas.length; i++) {
      if (deltas[i] > deltas[peak]) peak = i;
    }
    expect(
      peak,
      lessThanOrEqualTo(1),
      reason:
          'the movement peaks at frame $peak of ${deltas.length}: '
          '${deltas.map((d) => d.toStringAsFixed(1)).join(', ')}',
    );
  });

  testWidgets('it settles exactly, and the outgoing card is gone by then', (
    tester,
  ) async {
    final harness = MotionHarness(tester);
    await harness.pump(const ['a', 'b', 'c']);
    await harness.give(const ['b', 'c']);
    await tester.pump(SynapseMotion.listRemoval);
    await tester.pump(SynapseMotion.listRemoval);
    await tester.pump();

    expect(harness.top('b'), 0);
    expect(harness.top('a'), isNull);

    await tester.pump(const Duration(milliseconds: 100));
    expect(harness.top('b'), 0);
  });

  testWidgets('a re-ranked collection does not interrupt the departure', (
    tester,
  ) async {
    final harness = MotionHarness(tester);
    await harness.pump(const ['a', 'b', 'c']);
    await harness.give(const ['b', 'c']);
    for (var frame = 0; frame < 5; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final mid = harness.top('b')!;
    expect(mid, lessThan(100));

    await harness.give(const ['c', 'b']);

    var previous = mid;
    for (var frame = 0; frame < 12; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      final now = harness.top('b');
      if (now == null) break;
      expect(
        now,
        lessThanOrEqualTo(previous + 0.01),
        reason:
            'the coming card moved backwards at frame $frame: $previous → $now',
      );
      previous = now;
    }
    await tester.pump(SynapseMotion.listRemoval);
    await tester.pump();

    expect(harness.top('a'), isNull);
    expect(harness.top('b'), isNotNull);
  });

  testWidgets('the empty state waits for the departure, frame by frame', (
    tester,
  ) async {
    final harness = MotionHarness(tester);
    await harness.pump(const ['a']);
    await harness.give(const <String>[]);
    final frames = SynapseMotion.listRemoval.inMilliseconds ~/ 16;
    for (var frame = 0; frame < frames; frame++) {
      if (harness.top('a') != null) {
        expect(
          find.text('EMPTY'),
          findsNothing,
          reason: 'the empty state appeared while the card was still leaving',
        );
      }
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump(SynapseMotion.listRemoval);
    await tester.pump();
    expect(find.text('EMPTY'), findsOneWidget);
  });
}
