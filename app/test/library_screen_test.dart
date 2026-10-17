library;

import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/presentation/notebook/note_tag_picker.dart';

import 'note_editor_toolbar_test.dart' show focusAndRaiseKeyboard, toolbarKey;
import 'support/test_harness.dart';

Finder searchField() => find.byWidgetPredicate(
  (widget) =>
      widget is TextField &&
      widget.decoration?.labelText == 'Search your notes',
);

Future<void> openTagPicker(WidgetTester tester) async {
  addTearDown(tester.view.reset);
  await focusAndRaiseKeyboard(tester);

  await tester.ensureVisible(toolbarKey('Tags'));
  await tester.pumpAndSettle();
  await tester.tap(toolbarKey('Tags'));
  await tester.pumpAndSettle();
}

Finder inSheet(Finder matching) =>
    find.descendant(of: find.byType(NoteTagPickerSheet), matching: matching);

Finder tagSearchField() => find.byWidgetPredicate(
  (widget) =>
      widget is TextField &&
      widget.decoration?.labelText == 'Search or create a tag',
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
  });

  group('the note page shows and edits its tags', () {
    testWidgets('a tag can be added, and the row counts it', (tester) async {
      final database = await seedTwo();

      await pumpApp(tester, database, initialLocation: '/notes/espresso');

      await openTagPicker(tester);

      await tester.enterText(tagSearchField(), 'kitchen');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create #kitchen'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(find.byType(NoteTagPickerSheet), findsOneWidget);
      expect(
        tester.widget<TextField>(tagSearchField()).controller?.text,
        isEmpty,
      );
      await tester.tap(find.byTooltip('Close the tag picker'));
      await tester.pumpAndSettle();

      expect(find.text('1 tag'), findsOneWidget);

      final stored = await repositoryOf(createTestContainer(database))
          .tagsOn('espresso');
      expect(stored.valueOrNull!.map((t) => t.name), ['kitchen']);

      expect(find.text('Espresso'), findsWidgets);
    });

    testWidgets('a tag can be cleared again', (tester) async {
      final database = await seedTwo();
      await seedTags(database, 'espresso', ['kitchen']);

      await pumpApp(tester, database, initialLocation: '/notes/espresso');
      await openTagPicker(tester);

      expect(inSheet(find.text('#kitchen')), findsOneWidget);
      await tester.tap(inSheet(find.byTooltip('Remove #kitchen')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      await tester.tap(find.byTooltip('Close the tag picker'));
      await tester.pumpAndSettle();

      expect(find.textContaining(RegExp(r'^\d+ tags?$')), findsNothing);
      final stored = await repositoryOf(createTestContainer(database))
          .tagsOn('espresso');
      expect(stored.valueOrNull, isEmpty);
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
