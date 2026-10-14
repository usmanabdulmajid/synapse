library;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

const double minimumTarget = 44;

void expectAnnounced(WidgetTester tester, Finder control, String name) {
  final data = tester.getSemantics(control).getSemanticsData();
  final announced = data.label.isNotEmpty ? data.label : data.tooltip;
  expect(
    announced,
    name,
    reason: 'the control is announced as "$announced" rather than "$name"',
  );
  expect(
    data.hasAction(SemanticsAction.tap),
    isTrue,
    reason: '"$name" carries no tap action, so it is not operable',
  );
}

Future<void> expectFocusable(WidgetTester tester, Finder control) async {
  for (final element
      in find.ancestor(of: control, matching: find.byType(Focus)).evaluate()) {
    final node = (element.widget as Focus).focusNode;
    if (node == null) continue;
    node.requestFocus();
    await tester.pump();
    if (node.hasFocus) return;
  }
  fail('the control cannot be focused, so a keyboard cannot reach it');
}

void expectMinimumTarget(WidgetTester tester, Finder control) {
  final size = tester.getSize(control);
  expect(
    size.width,
    greaterThanOrEqualTo(minimumTarget),
    reason: 'the control is ${size.width} wide, below $minimumTarget',
  );
  expect(
    size.height,
    greaterThanOrEqualTo(minimumTarget),
    reason: 'the control is ${size.height} tall, below $minimumTarget',
  );
}
