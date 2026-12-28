library;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/presentation/settings/settings_rows.dart';

import 'support/test_harness.dart';

const double minimumTarget = 44;

Future<void> pumpTallSettings(
  WidgetTester tester,
  AppDatabase database, {
  String location = '/settings',
}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await pumpApp(tester, database, initialLocation: location);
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

void expectRowAnnounced(WidgetTester tester, String title) {
  final row = find.widgetWithText(SettingsRow, title);
  expect(row, findsOneWidget, reason: '"$title" is not on the page');
  final data = tester.getSemantics(row).getSemanticsData();
  expect(
    data.label,
    startsWith(title),
    reason: 'the row is announced as "${data.label}", not "$title…"',
  );
  expect(
    data.hasAction(SemanticsAction.tap),
    isTrue,
    reason: '"$title" carries no tap action, so it is not operable',
  );
  expectMinimumTarget(tester, row);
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
  testWidgets('the overview is five named destinations and no controls', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpTallSettings(tester, database);

    for (final title in [
      'Answer generation',
      'Search & indexing',
      'Notebook & data',
      'Privacy & storage',
      'Advanced / Demo',
    ]) {
      expectRowAnnounced(tester, title);
    }

    expect(apiKeyField(), findsNothing);
    expect(find.text('Clear all notes'), findsNothing);

    handle.dispose();
  });

  testWidgets(
    'the key field, its reveal control and the save button are named',
    (tester) async {
      final handle = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpTallSettings(tester, database, location: '/settings/answer');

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
      await tester.enterText(field, 'gsk_test_key');
      await tester.pump();
      expectAnnounced(tester, save, 'Save key');
      expectMinimumTarget(tester, save);

      handle.dispose();
    },
  );

  testWidgets('section headings are announced as headings, not loose text', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpTallSettings(tester, database, location: '/settings/data');

    final heading = find.bySemanticsLabel('Backup & restore');
    expect(heading, findsOneWidget);
    final data = tester.getSemantics(heading).getSemanticsData();
    expect(data.flagsCollection.isHeader, isTrue);
    expect(
      data.label,
      'Backup & restore',
      reason: 'the heading must not swallow the sentence under it',
    );

    handle.dispose();
  });

  testWidgets('the indexing control is named and large enough to hit', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpTallSettings(tester, database, location: '/settings/indexing');

    expectRowAnnounced(tester, 'Index now');
    expect(find.textContaining('Every passage is indexed'), findsOneWidget);

    handle.dispose();
  });

  testWidgets('the notebook and sample controls are named and large enough', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpTallSettings(tester, database, location: '/settings/data');
    for (final title in [
      'Export notebook',
      'Choose a file to import',
      'Import the last export instead',
      'Clear all notes',
    ]) {
      expectRowAnnounced(tester, title);
    }

    handle.dispose();
  });

  testWidgets('the sample controls are named and large enough to hit', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpTallSettings(tester, database, location: '/settings/advanced');
    for (final title in ['Load sample notes', 'Replace with sample notes']) {
      expectRowAnnounced(tester, title);
    }

    handle.dispose();
  });

  testWidgets('the destructive control is named in the question it asks', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpTallSettings(tester, database, location: '/settings/data');

    await tester.tap(find.widgetWithText(SettingsRow, 'Clear all notes'));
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

  testWidgets('replacing sample notes asks a named question before it acts', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpTallSettings(tester, database, location: '/settings/advanced');

    await tester.tap(
      find.widgetWithText(SettingsRow, 'Replace with sample notes'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Replace your notebook?'), findsOneWidget);
    final confirming = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, 'Replace notes'),
    );
    expectAnnounced(tester, confirming, 'Replace notes');
    expectMinimumTarget(tester, confirming);

    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pump(const Duration(milliseconds: 50));
    handle.dispose();
  });
}
