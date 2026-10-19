library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/presentation/notebook/notes_providers.dart';
import 'package:synapse_app/presentation/notes/notes_screen.dart';

import 'notes_flow_test.dart' show cardTitled, repositoryFor;
import 'support/list_animation.dart';
import 'support/test_harness.dart';

void useTallPhone(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(400, 1400);
  addTearDown(tester.view.reset);
}

Future<void> seedAt(AppDatabase database, String id, String title, int day) {
  final at = DateTime(2026, 10, day);
  return repositoryFor(database).saveNote(
    Note(
      id: id,
      title: title,
      body: 'The body of $title.',
      updatedAt: at,
      createdAt: at,
    ),
  );
}

List<String> cardTitles(WidgetTester tester) => [
  for (final card in tester.widgetList<NoteCard>(find.byType(NoteCard)))
    card.title,
];

Future<void> deleteByLongPress(WidgetTester tester, String title) async {
  await tester.longPress(cardTitled(title));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  expect(find.text('Delete this note?'), findsOneWidget);
  await tester.tap(find.text('Delete'));
  await tester.pump();
}

void main() {
  for (final (name, title) in [
    ('the first', 'Charlie'),
    ('a middle one', 'Bravo'),
    ('the last', 'Alpha'),
  ]) {
    testWidgets('deleting $name animates that card out and keeps the rest', (
      tester,
    ) async {
      useTallPhone(tester);
      useTallPhone(tester);
      final database = createTestDatabase();
      addTearDown(database.close);

      await seedAt(database, 'a', 'Alpha', 1);
      await seedAt(database, 'b', 'Bravo', 2);
      await seedAt(database, 'c', 'Charlie', 3);

      await pumpApp(tester, database);
      expect(cardTitles(tester), ['Charlie', 'Bravo', 'Alpha']);

      await deleteByLongPress(tester, title);

      expect(
        cardTitles(tester),
        contains(title),
        reason: 'the deleted card vanished between frames instead of leaving',
      );
      final survivors = [
        for (final t in ['Charlie', 'Bravo', 'Alpha'])
          if (t != title) t,
      ];

      await settleNoteRemoval(tester);
      expect(cardTitles(tester), survivors);
      expect(find.text('No notes yet'), findsNothing);
    });
  }

  testWidgets('deleting the only note shows the empty state after it leaves', (
    tester,
  ) async {
    useTallPhone(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedAt(database, 'only', 'Only note', 1);

    await pumpApp(tester, database);
    await deleteByLongPress(tester, 'Only note');

    expect(
      find.text('No notes yet'),
      findsNothing,
      reason: 'the empty state cut the last card’s departure short',
    );
    expect(cardTitles(tester), ['Only note']);

    await settleNoteRemoval(tester);
    expect(cardTitles(tester), isEmpty);
    expect(find.text('No notes yet'), findsOneWidget);
  });

  testWidgets('a refresh during the animation neither duplicates nor revives', (
    tester,
  ) async {
    useTallPhone(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedAt(database, 'a', 'Alpha', 1);
    await seedAt(database, 'b', 'Bravo', 2);

    await pumpApp(tester, database);
    await deleteByLongPress(tester, 'Bravo');

    final container = ProviderScope.containerOf(
      tester.element(find.byType(NotesScreen)),
    );
    await tester.runAsync(
      () => container.read(notesProvider.notifier).reload(),
    );
    await tester.pump();

    expect(
      cardTitles(tester).where((t) => t == 'Bravo').length,
      lessThanOrEqualTo(1),
      reason: 'the note is leaving twice — one deletion, two removals',
    );
    expect(find.text('Bravo'), findsOneWidget);

    await settleNoteRemoval(tester);
    expect(cardTitles(tester), ['Alpha']);
    expect(find.text('Bravo'), findsNothing);
  });

  testWidgets('the list keeps its scroll position across a deletion', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    for (var i = 0; i < 8; i++) {
      await seedAt(database, 'n$i', 'Note $i', 10 - i);
    }

    await pumpApp(tester, database);
    final list = find.byType(Scrollable).last;
    await tester.drag(list, const Offset(0, -300));
    await tester.pump();
    final before = tester.getRect(find.byType(NoteCard).first).top;

    final firstTitle = cardTitles(tester).first;
    await deleteByLongPress(tester, firstTitle);
    await settleNoteRemoval(tester);

    expect(
      tester.getRect(find.byType(NoteCard).first).top,
      closeTo(before, 1),
      reason: 'the list scrolled itself while a card was leaving',
    );
  });
}
