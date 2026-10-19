import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_core/synapse_core.dart';
import 'package:synapse_app/design/design.dart';

void main() {
  testWidgets('measure the following card during a removal', (tester) async {
    var notes = ['a', 'b', 'c'];
    late StateSetter rebuild;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              rebuild = setState;
              return AnimatedItemList<String>(
                items: notes,
                idOf: (item) => item,
                itemBuilder: (context, item, animation) =>
                    SizedBox(height: 100, child: Text('card $item')),
              );
            },
          ),
        ),
      ),
    );
    await tester.pump();
    final first = tester.getTopLeft(find.text('card b')).dy;

    rebuild(() => notes = ['b', 'c']);
    await tester.pump();
    final tops = <double>[];
    final stamps = <int>[];
    for (var frame = 0; frame < 20; frame++) {
      tops.add(tester.getTopLeft(find.text('card b')).dy);
      stamps.add(frame * 16);
      await tester.pump(const Duration(milliseconds: 16));
    }
    // ignore: avoid_print
    print('start=$first');
    for (var i = 0; i < tops.length; i++) {
      final delta = i == 0 ? tops[i] - first : tops[i] - tops[i - 1];
      // ignore: avoid_print
      print(
        't=${stamps[i]}ms top=${tops[i].toStringAsFixed(2)} delta=${delta.toStringAsFixed(2)}',
      );
    }
  });
}
