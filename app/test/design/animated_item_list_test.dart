library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

class ListHarness {
  ListHarness(this.tester);

  final WidgetTester tester;
  late StateSetter _rebuild;
  List<String>? items;

  final Map<String, int> draws = {};

  Future<void> pump(List<String>? initial) async {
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
                itemBuilder: (context, item, animation) {
                  draws[item] = (draws[item] ?? 0) + 1;
                  return Text(item);
                },
                empty: const Text('EMPTY'),
                loading: const Text('LOADING'),
              );
            },
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> give(List<String>? next) async {
    _rebuild(() => items = next);
    await tester.pump();
  }

  Future<void> settle() async {
    await tester.pump(SynapseMotion.listRemoval);
    await tester.pump(SynapseMotion.listRemoval);
    await tester.pump();
  }

  List<String> get visible {
    final shown = <String>[];
    for (final element in find.byType(Text).evaluate()) {
      final text = element.widget as Text;
      final data = text.data;
      if (data == null || data == 'EMPTY' || data == 'LOADING') continue;
      shown.add(data);
    }
    return shown;
  }
}

void main() {
  group('removing an item', () {
    for (final (name, removeAt) in [
      ('the first', 0),
      ('a middle one', 1),
      ('the last', 2),
    ]) {
      testWidgets('$name animates out and the rest keep their order', (
        tester,
      ) async {
        final harness = ListHarness(tester);
        await harness.pump(const ['a', 'b', 'c']);
        expect(harness.visible, ['a', 'b', 'c']);

        final before = harness.visible.toList()..removeAt(removeAt);
        await harness.give([
          for (final item in ['a', 'b', 'c'])
            if (item != ['a', 'b', 'c'][removeAt]) item,
        ]);

        expect(
          harness.visible.length,
          3,
          reason: 'the departing item is still on screen while it collapses',
        );
        await harness.settle();
        expect(harness.visible, before);
      });
    }

    testWidgets('the departing widget is the captured item, not an index', (
      tester,
    ) async {
      final harness = ListHarness(tester);
      await harness.pump(const ['a', 'b', 'c']);

      await harness.give(const ['b', 'c']);
      final drawn = harness.visible;
      expect(drawn, containsAll(<String>['a', 'b']));
      expect(
        harness.visible.where((item) => item == 'b').length,
        1,
        reason: 'b must not be drawn twice: once as itself, once as the exit',
      );
      await harness.settle();
      expect(harness.visible, ['b', 'c']);
    });

    testWidgets('a second update without the item does not remove it again', (
      tester,
    ) async {
      final harness = ListHarness(tester);
      await harness.pump(const ['a', 'b', 'c']);
      await harness.give(const ['b', 'c']);

      await harness.give(const ['b', 'c']);
      expect(
        harness.visible.where((item) => item == 'a').length,
        1,
        reason: 'the departed item was removed twice — two exits for one note',
      );
      await harness.settle();
      expect(harness.visible, ['b', 'c']);
      expect(find.text('a'), findsNothing);
    });
  });

  group('inserting an item', () {
    testWidgets('lands where the new collection puts it', (tester) async {
      final harness = ListHarness(tester);
      await harness.pump(const ['a', 'c']);
      await harness.give(const ['a', 'b', 'c']);
      await harness.settle();
      expect(harness.visible, ['a', 'b', 'c']);
    });

    testWidgets('an insertion during a removal is not lost', (tester) async {
      final harness = ListHarness(tester);
      await harness.pump(const ['a', 'b']);
      await harness.give(const ['b', 'c']);
      await harness.settle();
      expect(harness.visible, ['b', 'c']);
    });
  });

  group('a reorder', () {
    testWidgets('applies in place to the new order, without rebuilding', (
      tester,
    ) async {
      final harness = ListHarness(tester);
      await harness.pump(const ['a', 'b', 'c']);
      await harness.give(const ['c', 'a', 'b']);
      await harness.settle();
      expect(harness.visible, ['c', 'a', 'b']);
    });

    testWidgets('keeps the scroll position, which a rebuild would lose', (
      tester,
    ) async {
      final harness = ListHarness(tester);
      await harness.pump([for (var i = 0; i < 30; i++) 'n$i']);
      final scroll = find.byType(Scrollable).last;
      await tester.drag(scroll, const Offset(0, -600));
      await tester.pump();
      final offset =
          tester.widget<Scrollable>(scroll).controller?.offset ??
          Scrollable.of(tester.element(find.text('n3'))).position.pixels;

      await harness.give([for (var i = 0; i < 30; i++) 'n${29 - i}']);
      await harness.settle();

      expect(
        Scrollable.of(tester.element(find.text('n3'))).position.pixels,
        closeTo(offset, 0.5),
        reason: 'the reorder scrolled the list',
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('what the caller does not know yet', () {
    testWidgets('null keeps the shown collection and shows no spinner', (
      tester,
    ) async {
      final harness = ListHarness(tester);
      await harness.pump(const ['a', 'b']);
      await harness.give(null);
      await harness.settle();
      expect(harness.visible, ['a', 'b']);
      expect(find.text('LOADING'), findsNothing);
    });

    testWidgets('the loading state shows only when nothing has arrived', (
      tester,
    ) async {
      final harness = ListHarness(tester);
      await harness.pump(null);
      expect(find.text('LOADING'), findsOneWidget);
    });
  });

  group('the empty state', () {
    testWidgets('waits for the last removal to finish', (tester) async {
      final harness = ListHarness(tester);
      await harness.pump(const ['a']);
      await harness.give(const <String>[]);
      await tester.pump();
      expect(
        find.text('EMPTY'),
        findsNothing,
        reason: 'the empty state cut the last card’s departure short',
      );
      expect(harness.visible, ['a']);
      await harness.settle();
      expect(find.text('EMPTY'), findsOneWidget);
      expect(harness.visible, isEmpty);
    });

    testWidgets('shows at once when the collection arrived empty', (
      tester,
    ) async {
      final harness = ListHarness(tester);
      await harness.pump(const <String>[]);
      expect(find.text('EMPTY'), findsOneWidget);
    });
  });
}
