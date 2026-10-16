library;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';

import 'support/test_harness.dart';

const double minimumTarget = 44;

Future<void> pumpTallSettings(WidgetTester tester, AppDatabase database) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await pumpApp(tester, database, initialLocation: '/settings');
}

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

Finder apiKeyField() => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == 'API key',
);

void main() {
  testWidgets(
    'the key field, its reveal control and the save button are named',
    (tester) async {
      final handle = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpTallSettings(tester, database);

      final field = apiKeyField();
      expectAnnounced(
        tester,
        find.descendant(of: field, matching: find.byType(EditableText)),
        'API key',
      );
      expectMinimumTarget(tester, field);

      final reveal = find.widgetWithIcon(IconButton, LucideIcons.eye);
      expectAnnounced(tester, reveal, 'Show key');
      expectMinimumTarget(tester, reveal);

      final save = find.widgetWithText(FilledButton, 'Save key');
      expectAnnounced(tester, save, 'Save key');
      expectMinimumTarget(tester, save);

      handle.dispose();
    },
  );

  testWidgets('the data controls are each named and large enough to hit', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpTallSettings(tester, database);

    for (final label in [
      'Index now',
      'Load sample notes',
      'Replace with sample notes',
      'Clear all notes',
    ]) {
      final control = find.widgetWithText(OutlinedButton, label);
      expect(control, findsOneWidget, reason: '"$label" is not on the screen');
      expectAnnounced(tester, control, label);
      expectMinimumTarget(tester, control);
    }

    handle.dispose();
  });

  testWidgets('the destructive control is named in the question it asks', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpTallSettings(tester, database);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Clear all notes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Delete every note?'), findsOneWidget);

    final confirming = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, 'Delete all'),
    );
    expect(confirming, findsOneWidget);
    expectAnnounced(tester, confirming, 'Delete all');
    expectMinimumTarget(tester, confirming);

    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pump(const Duration(milliseconds: 50));
    handle.dispose();
  });
}
