library;

import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/presentation/notebook/notebook_delete.dart';
import 'package:synapse_app/domain/library.dart';

import 'support/test_harness.dart';

Finder searchField() => find.byWidgetPredicate(
  (widget) =>
      widget is TextField &&
      widget.decoration?.labelText == 'Search your notes',
);

Finder tagField() => find.byWidgetPredicate(
  (widget) =>
      widget is TextField && widget.decoration?.labelText == 'Add a tag',
);

Finder scopeOption(String label) => find.widgetWithText(OutlinedButton, label);

Future<void> searchFor(WidgetTester tester, String term) async {
  await tester.tap(find.byTooltip('Search'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.enterText(searchField(), term);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

List<String> resultTitles(WidgetTester tester) => [
  for (final card in tester.widgetList<NoteCard>(find.byType(NoteCard)))
    card.title,
];

Future<void> seedNote(
  AppDatabase database, {
  required String id,
  required String title,
  required String body,
}) => repositoryOf(createTestContainer(database))
    .saveNote(
      Note(
        id: id,
        title: title,
        body: body,
        updatedAt: DateTime(2026, 10, 3),
        createdAt: DateTime(2026, 10, 3),
      ),
    )
    .then((_) {});

Future<String> seedNotebook(
  AppDatabase database, {
  required String name,
  required List<String> noteIds,
}) async {
  final repository = repositoryOf(createTestContainer(database));
  final id = (await repository.saveNotebook(name: name)).valueOrNull!;
  for (final noteId in noteIds) {
    await repository.setNotebookOn(noteId, id);
  }
  return id;
}

Future<void> seedTags(
  AppDatabase database,
  String noteId,
  List<String> names,
) =>
    repositoryOf(createTestContainer(database))
        .setTagsOn(noteId, names)
        .then((_) {});

void main() {
  Future<AppDatabase> seedTwo() async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(
      database,
      id: 'espresso',
      title: 'Espresso',
      body: 'The espresso machine needs a descaler every second month.',
    );
    await seedNote(
      database,
      id: 'kettle',
      title: 'Kettle',
      body: 'The kettle also needs a descaler when the scale builds up.',
    );
    return database;
  }

  group('a narrowed search', () {
    testWidgets('cannot show an out-of-scope note, and the wide search can', (
      tester,
    ) async {
      final database = await seedTwo();
      await seedTags(database, 'espresso', ['kitchen']);

      await pumpApp(tester, database);
      await searchFor(tester, 'descaler');

      expect(resultTitles(tester), hasLength(2));

      await tester.tap(scopeOption('#kitchen'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final narrowed = resultTitles(tester);
      expect(narrowed, hasLength(1));
      expect(narrowed.single, contains('espresso'));
      expect(
        narrowed.single,
        isNot(contains('kettle')),
        reason: 'the kettle note carries no #kitchen tag',
      );

      await tester.tap(scopeOption('All notes'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(resultTitles(tester), hasLength(2));
    });

    testWidgets('to a notebook excludes a note that is not in it', (
      tester,
    ) async {
      final database = await seedTwo();
      await seedNotebook(database, name: 'Work', noteIds: ['espresso']);

      await pumpApp(tester, database);
      await searchFor(tester, 'descaler');
      expect(resultTitles(tester), hasLength(2));

      await tester.tap(scopeOption('Work'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final narrowed = resultTitles(tester);
      expect(narrowed, hasLength(1));
      expect(narrowed.single, contains('espresso'));
    });
  });

  group('the note page shows and edits its organisation', () {
    testWidgets('a tag can be added, and appears as a selected chip', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final database = await seedTwo();

      await pumpApp(tester, database, initialLocation: '/notes/espresso');

      await tester.enterText(tagField(), 'kitchen');
      await tester.pump();

      await tester.tap(find.widgetWithText(TextButton, 'Tag'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(await tagFieldText(tester), isEmpty);

      final chip = find.widgetWithText(FilterChip, '#kitchen');
      expect(chip, findsOneWidget);

      final data = tester.getSemantics(chip).getSemanticsData();
      expect(data.label, '#kitchen', reason: 'the chip has no accessible name');
      expect(
        data.flagsCollection.isSelected,
        Tristate.isTrue,
        reason: 'the chip does not announce that this note carries the tag',
      );

      final stored = await repositoryOf(createTestContainer(database))
          .tagsOn('espresso');
      expect(stored.valueOrNull!.map((t) => t.name), ['kitchen']);

      expect(find.text('Espresso'), findsWidgets);

      handle.dispose();
    });

    testWidgets('a tag can be cleared again', (tester) async {
      final handle = tester.ensureSemantics();
      final database = await seedTwo();
      await seedTags(database, 'espresso', ['kitchen']);

      await pumpApp(tester, database, initialLocation: '/notes/espresso');

      final chip = find.widgetWithText(FilterChip, '#kitchen');
      expect(chip, findsOneWidget);

      await tester.tap(chip);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.widgetWithText(FilterChip, '#kitchen'), findsNothing);
      final stored = await repositoryOf(createTestContainer(database))
          .tagsOn('espresso');
      expect(stored.valueOrNull, isEmpty);

      handle.dispose();
    });

    testWidgets('the note page names the notebook it is in', (tester) async {
      final database = await seedTwo();
      await seedNotebook(database, name: 'Work', noteIds: ['espresso']);

      await pumpApp(tester, database, initialLocation: '/notes/espresso');

      expect(find.text('Work'), findsWidgets);
      expect(
        find.textContaining('Deleting that notebook keeps this note'),
        findsOneWidget,
      );
    });
  });

  group('deleting a notebook', () {
    testWidgets('states what happens to its notes before it happens', (
      tester,
    ) async {
      final database = await seedTwo();
      await seedNotebook(
        database,
        name: 'Work',
        noteIds: ['espresso', 'kettle'],
      );

      await pumpApp(tester, database, initialLocation: '/notes/espresso');

      await tester.tap(find.widgetWithText(TextButton, 'Delete “Work”'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Delete “Work”?'), findsOneWidget);
      expect(
        find.textContaining('does not delete its 2 notes'),
        findsOneWidget,
        reason: 'the confirmation does not say what happens to the notes',
      );
      expect(
        find.textContaining('move to All notes'),
        findsOneWidget,
        reason: 'the confirmation does not say where the notes go',
      );

      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pump(const Duration(milliseconds: 300));
      final notebooks = await repositoryOf(createTestContainer(database))
          .listNotebooks();
      expect(notebooks.valueOrNull!.map((n) => n.name), ['Work']);
    });

    testWidgets('agreeing removes the notebook and keeps every note', (
      tester,
    ) async {
      final database = await seedTwo();
      await seedNotebook(
        database,
        name: 'Work',
        noteIds: ['espresso', 'kettle'],
      );

      await pumpApp(tester, database, initialLocation: '/notes/espresso');
      await tester.tap(find.widgetWithText(TextButton, 'Delete “Work”'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.widgetWithText(FilledButton, 'Delete notebook'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final repository = repositoryOf(createTestContainer(database));
      expect((await repository.listNotebooks()).valueOrNull, isEmpty);

      final notes = (await repository.listNotes()).valueOrNull!;
      expect(notes.map((n) => n.id), containsAll(['espresso', 'kettle']));
      expect(notes.every((n) => n.notebookId == null), isTrue);

      expect(find.text('Work'), findsNothing);
      expect(find.textContaining('Not in a notebook'), findsOneWidget);
    });

    testWidgets('the message names the actual count, and reads honestly when '
        'the notebook is empty', (tester) async {
      expect(
        notebookDeletionMessage(
          const Notebook(id: 'a', name: 'Empty', noteCount: 0),
        ),
        contains('removes the notebook and nothing else'),
      );
      expect(
        notebookDeletionMessage(
          const Notebook(id: 'a', name: 'One', noteCount: 1),
        ),
        contains('does not delete its 1 note.'),
      );
      expect(
        notebookDeletionMessage(
          const Notebook(id: 'a', name: 'Many', noteCount: 7),
        ),
        contains('does not delete its 7 notes.'),
      );
    });
  });

  group('the accessibility of the scope control', () {
    testWidgets('each option is named, and the chosen one is announced', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final database = await seedTwo();
      await seedTags(database, 'espresso', ['kitchen']);

      await pumpApp(tester, database);
      await searchFor(tester, 'descaler');

      final allNotes = tester
          .getSemantics(scopeOption('All notes'))
          .getSemanticsData();
      expect(allNotes.label, 'All notes');
      expect(allNotes.flagsCollection.isSelected, Tristate.isTrue);

      final kitchen = tester
          .getSemantics(scopeOption('#kitchen'))
          .getSemanticsData();
      expect(kitchen.label, '#kitchen');
      expect(kitchen.flagsCollection.isSelected, Tristate.isFalse);

      await tester.tap(scopeOption('#kitchen'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        tester
            .getSemantics(scopeOption('#kitchen'))
            .getSemanticsData()
            .flagsCollection
            .isSelected,
        Tristate.isTrue,
      );
      expect(
        tester
            .getSemantics(scopeOption('All notes'))
            .getSemanticsData()
            .flagsCollection
            .isSelected,
        Tristate.isFalse,
      );

      expect(find.bySemanticsLabel('All notes'), findsOneWidget);
      expect(find.bySemanticsLabel('#kitchen'), findsOneWidget);

      handle.dispose();
    });
  });
}

Future<String> tagFieldText(WidgetTester tester) async =>
    tester.widget<TextField>(tagField()).controller?.text ?? '';
