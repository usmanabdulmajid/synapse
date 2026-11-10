library;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/presentation/editor/note_editor_screen.dart';
import 'package:synapse_app/presentation/notes/notes_screen.dart';

import 'support/accessibility.dart';
import 'support/focus_stops.dart';
import 'support/test_harness.dart';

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

Future<void> openEditorMenu(WidgetTester tester) async {
  await tester.tap(find.byTooltip('More note actions'));
  await tester.pumpAndSettle();
}

Finder probeCard() =>
    find.ancestor(of: find.text('Probe note'), matching: find.byType(NoteCard));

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
      await openEditorMenu(tester);
      await tester.tap(find.text('Delete note'));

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

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(TextButton, 'Cancel'),
        ),
      );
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
      await tester.tap(find.byTooltip('Delete selected notes'));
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
    testWidgets('search and a note card are each named and reachable', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedOneNote(database);

      await pumpApp(tester, database);

      final search = find.byKey(noteSearchControl);
      expectAnnounced(tester, search, 'Search your notes');
      await expectFocusable(tester, search);
      expectMinimumTarget(tester, search);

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
        0,
        reason: 'a preview card adds no second ink well inside itself',
      );
      expect(
        data.hasAction(SemanticsAction.tap),
        isTrue,
        reason: 'the card’s own node is the one tap target',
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
      await tester.tap(find.byKey(noteSearchControl));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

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

      final close = find.widgetWithIcon(IconButton, LucideIcons.arrow_left);
      expectAnnounced(tester, close, 'Close note');
      await expectFocusable(tester, close);
      expectMinimumTarget(tester, close);

      final menu = find.widgetWithIcon(
        IconButton,
        LucideIcons.ellipsis_vertical,
      );
      expectAnnounced(tester, menu, 'More note actions');
      await expectFocusable(tester, menu);
      expectMinimumTarget(tester, menu);

      await openEditorMenu(tester);
      expectAnnounced(tester, find.text('Read note'), 'Read note');
      expectAnnounced(tester, find.text('Delete note'), 'Delete note');

      await tester.tapAt(const Offset(200, 700));
      await tester.pumpAndSettle();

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

      final bodyField = find.byKey(noteBodyField);
      expectAnnounced(tester, bodyField, 'Note body');
      await expectFocusable(tester, bodyField);
      expectMinimumTarget(tester, bodyField);

      handle.dispose();
    });
  });
}
