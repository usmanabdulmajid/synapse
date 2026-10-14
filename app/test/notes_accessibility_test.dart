library;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/domain/entities.dart';

import 'support/focus_stops.dart';
import 'support/test_harness.dart';

const double minimumTarget = 44;

Future<void> seedOneNote(AppDatabase database) async {
  await repositoryOf(createTestContainer(database)).saveNote(
    Note(
      id: 'probe',
      title: 'Probe note',
      body: 'The spare key is under the third flowerpot.',
      updatedAt: DateTime(2026, 10, 3),
      createdAt: DateTime(2026, 10, 3),
    ),
  );
}

Finder probeCard() => find.byWidgetPredicate(
  (widget) =>
      widget is ListTile &&
      widget.title is Text &&
      (widget.title! as Text).data == 'Probe note',
);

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

void main() {
  group('the delete confirmation names its confirming control', () {
    testWidgets('the button that deletes is announced as "Delete"', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedOneNote(database);

      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await tester.tap(find.byTooltip('Delete note'));

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Delete this note?'), findsOneWidget);

      final confirming = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Delete'),
      );
      expect(confirming, findsOneWidget);
      expectAnnounced(tester, confirming, 'Delete');
      await expectFocusable(tester, confirming);
      expectMinimumTarget(tester, confirming);

      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(
        (await repositoryOf(createTestContainer(database)).getNote('probe'))
            .isOk,
        isTrue,
      );
      handle.dispose();
    });

    testWidgets('the list asks the same question, and names the same control', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedOneNote(database);

      await pumpApp(tester, database);

      await tester.longPress(probeCard());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Delete this note?'), findsOneWidget);

      final confirming = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Delete'),
      );
      expect(confirming, findsOneWidget);
      expectAnnounced(tester, confirming, 'Delete');
      handle.dispose();
    });
  });

  group('the controls on the notes list', () {
    testWidgets('search, create and a note card are each named and reachable', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedOneNote(database);

      await pumpApp(tester, database);

      final search = find.widgetWithIcon(IconButton, LucideIcons.search);
      expectAnnounced(tester, search, 'Search');
      await expectFocusable(tester, search);
      expectMinimumTarget(tester, search);

      final create = find.widgetWithText(FilledButton, 'New note');
      expectAnnounced(tester, create, 'New note');
      await expectFocusable(tester, create);
      expectMinimumTarget(tester, create);

      final card = probeCard();
      expectAnnounced(
        tester,
        card,
        'Probe note\nThe spare key is under the third flowerpot.',
      );
      await expectFocusable(tester, card);
      expectMinimumTarget(tester, card);

      handle.dispose();
    });

    testWidgets('a card with a long press is still exactly one focus stop', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedOneNote(database);

      await pumpApp(tester, database);

      final card = probeCard();
      final data = tester.getSemantics(card).getSemanticsData();

      expect(
        data.label,
        'Probe note\nThe spare key is under the third flowerpot.',
      );
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      expect(data.hasAction(SemanticsAction.longPress), isTrue);

      expect(find.bySemanticsLabel(RegExp('Probe note')), findsOneWidget);
      expect(
        tapTargetsInside(card),
        1,
        reason: 'the card is one focus stop, so the long press added no second',
      );
      handle.dispose();
    });

    testWidgets('the search control is renamed when it becomes a close', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(tester, database);
      await tester.tap(find.widgetWithIcon(IconButton, LucideIcons.search));
      await tester.pump();

      expectAnnounced(
        tester,
        find.widgetWithIcon(IconButton, LucideIcons.x),
        'Close search',
      );
      handle.dispose();
    });
  });

  group('the controls on the note editor', () {
    testWidgets('save, delete and both fields are each named and reachable', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedOneNote(database);

      await pumpApp(tester, database, initialLocation: '/notes/probe');

      final save = find.widgetWithIcon(IconButton, LucideIcons.check);
      expectAnnounced(tester, save, 'Save and close');
      await expectFocusable(tester, save);
      expectMinimumTarget(tester, save);

      final delete = find.widgetWithIcon(IconButton, LucideIcons.trash);
      expectAnnounced(tester, delete, 'Delete note');
      await expectFocusable(tester, delete);
      expectMinimumTarget(tester, delete);

      final titleField = find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == 'Note title',
      );
      expectAnnounced(
        tester,
        find.descendant(of: titleField, matching: find.byType(EditableText)),
        'Note title',
      );
      await expectFocusable(tester, titleField);
      expectMinimumTarget(tester, titleField);

      final bodyField = find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == 'Note body',
      );
      expectAnnounced(
        tester,
        find.descendant(of: bodyField, matching: find.byType(EditableText)),
        'Note body',
      );
      await expectFocusable(tester, bodyField);
      expectMinimumTarget(tester, bodyField);

      handle.dispose();
    });
  });
}
