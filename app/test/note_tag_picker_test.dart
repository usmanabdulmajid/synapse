library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/failure.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/injection.dart';
import 'package:synapse_app/presentation/notebook/library_providers.dart';
import 'package:synapse_app/presentation/notebook/note_tag_picker.dart';

import 'note_editor_keyboard_inset_test.dart' show usePhoneScreen;
import 'note_editor_toolbar_test.dart' show focusAndRaiseKeyboard, toolbarKey;
import 'notes_flow_test.dart' show seedNote;
import 'support/accessibility.dart';
import 'support/test_harness.dart';

Finder searchField() => find.byWidgetPredicate(
  (widget) =>
      widget is TextField &&
      widget.decoration?.labelText == 'Search or create a tag',
);

Finder rowAdd() => find.widgetWithText(TextButton, 'Add');

Finder inSheet(Finder matching) =>
    find.descendant(of: find.byType(NoteTagPickerSheet), matching: matching);

Future<void> revealTags(WidgetTester tester) async {
  await tester.tap(find.widgetWithIcon(TextButton, LucideIcons.tag));
  await tester.pumpAndSettle();
}

Future<void> openFromRow(WidgetTester tester) async {
  await revealTags(tester);
  await tester.tap(rowAdd());
  await tester.pumpAndSettle();
}

Future<void> settleWrite(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
}

Future<List<String>> storedTags(AppDatabase database, String noteId) async {
  final result = await repositoryOf(createTestContainer(database))
      .tagsOn(noteId);
  return [for (final tag in result.valueOrNull!) tag.name];
}

Future<List<String>> storedCollection(AppDatabase database) async {
  final result = await repositoryOf(createTestContainer(database)).listTags();
  return [for (final tag in result.valueOrNull!) tag.name];
}

Future<void> seedTags(
  AppDatabase database,
  String noteId,
  List<String> names,
) => repositoryOf(createTestContainer(database)).setTagsOn(noteId, names);

Future<void> seedPair(AppDatabase database) async {
  await seedNote(database, id: 'probe', title: 'Probe note', body: 'A note.');
  await seedNote(database, id: 'other', title: 'Other note', body: 'Another.');
  await seedTags(database, 'other', ['kitchen']);
}

class _FailingActions extends LibraryActions {
  _FailingActions(super.ref);

  static const Failure _failure = StorageFailure(
    'the tags could not be written',
  );

  static const String message = 'Could not read your notes. Restart the app.';

  @override
  Future<Result<void>> setTags(String noteId, Iterable<String> names) async =>
      const Err(_failure);
}

void main() {
  group('one surface, two ways in', () {
    testWidgets('the metadata row opens the picker, and dismisses it', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'A note with no tags.',
      );

      await pumpApp(tester, database, initialLocation: '/notes/probe');

      expect(find.text('Add tags'), findsOneWidget);
      await revealTags(tester);
      expect(rowAdd(), findsOneWidget);

      expect(find.byType(NoteTagPickerSheet), findsNothing);
      await tester.tap(rowAdd());
      await tester.pumpAndSettle();
      expect(find.byType(NoteTagPickerSheet), findsOneWidget);

      await tester.tap(find.byTooltip('Close the tag picker'));
      await tester.pumpAndSettle();
      expect(find.byType(NoteTagPickerSheet), findsNothing);

      expect(find.text('Probe note'), findsWidgets);
    });

    testWidgets('the toolbar Tags key opens the same sheet', (tester) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedPair(database);
      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await focusAndRaiseKeyboard(tester);

      expect(find.byType(NoteTagPickerSheet), findsNothing);
      await tester.tap(toolbarKey('Tags'));
      await tester.pumpAndSettle();

      expect(find.byType(NoteTagPickerSheet), findsOneWidget);

      await tester.tap(find.byTooltip('Close the tag picker'));
      await tester.pumpAndSettle();
      expect(find.byType(NoteTagPickerSheet), findsNothing);
      expect(
        toolbarKey('Tags'),
        findsOneWidget,
        reason: 'the sheet took the keyboard away from the note it opened over',
      );
    });
  });

  group('the picker writes through', () {
    testWidgets('ticking a tag puts it on the note, unticking takes it off', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedPair(database);

      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await openFromRow(tester);

      expect(await storedTags(database, 'probe'), isEmpty);
      await tester.tap(inSheet(find.text('#kitchen')));
      await settleWrite(tester);

      expect(await storedTags(database, 'probe'), ['kitchen']);

      await tester.tap(inSheet(find.text('#kitchen')));
      await settleWrite(tester);

      expect(await storedTags(database, 'probe'), isEmpty);

      expect(await storedTags(database, 'other'), ['kitchen']);
      expect(await storedCollection(database), ['kitchen']);
    });

    testWidgets('search narrows the tags that exist, in a meaningful order', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'probe', title: 'Probe', body: 'A note.');
      for (final (id, tag) in const [
        ('a', 'garden'),
        ('b', 'kitchen'),
        ('c', 'garage'),
      ]) {
        await seedNote(database, id: id, title: id, body: 'A note.');
        await seedTags(database, id, [tag]);
      }

      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await openFromRow(tester);

      expect(titles(tester), ['#garage', '#garden', '#kitchen']);

      await tester.enterText(searchField(), 'gar');
      await tester.pumpAndSettle();
      expect(titles(tester), ['#garage', '#garden']);

      await tester.enterText(searchField(), 'kit');
      await tester.pumpAndSettle();
      expect(titles(tester), ['#kitchen']);

      await tester.enterText(searchField(), 'attic');
      await tester.pumpAndSettle();
      expect(titles(tester), isEmpty);
      expect(find.text('Create #attic'), findsOneWidget);
    });

    testWidgets('a name differing only by case or space makes no second tag', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'probe', title: 'Probe', body: 'A note.');

      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await openFromRow(tester);

      await tester.enterText(searchField(), ' Tea ');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create #Tea'));
      await settleWrite(tester);

      expect(await storedTags(database, 'probe'), ['tea']);
      expect(await storedCollection(database), ['tea']);

      await tester.enterText(searchField(), 'TEA');
      await tester.pumpAndSettle();
      expect(find.textContaining('Create #'), findsNothing);
      expect(titles(tester), ['#tea']);
      expect(
        tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
        isTrue,
        reason: 'the note carries the tag the reader just made',
      );

      await tester.tap(inSheet(find.text('#tea')));
      await settleWrite(tester);
      expect(await storedTags(database, 'probe'), isEmpty);
      expect(await storedCollection(database), isEmpty);
    });

    testWidgets('the inline chips detach without deleting the tag', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedPair(database);
      await seedTags(database, 'probe', ['kitchen']);

      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await revealTags(tester);
      expect(find.widgetWithText(FilterChip, '#kitchen'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilterChip, '#kitchen'));
      await settleWrite(tester);

      expect(await storedTags(database, 'probe'), isEmpty);

      expect(await storedCollection(database), ['kitchen']);
      expect(await storedTags(database, 'other'), ['kitchen']);
    });
  });

  group('the states the data source has', () {
    testWidgets('an empty library says so rather than showing nothing', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'probe', title: 'Probe', body: 'A note.');

      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await openFromRow(tester);

      expect(find.byType(CheckboxListTile), findsNothing);
      expect(
        find.textContaining('No tags yet'),
        findsOneWidget,
        reason: 'an empty picker has to say it is empty',
      );
    });

    testWidgets('the first frame is a loading state, not an empty one', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedPair(database);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(database)],
          child: MaterialApp(
            theme: SynapseTheme.light,
            home: const Scaffold(body: NoteTagPickerSheet(noteId: 'probe')),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(CheckboxListTile), findsNothing);

      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(CheckboxListTile), findsOneWidget);
    });

    testWidgets('a failed write is reported and ticks nothing', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedPair(database);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(database),
            libraryActionsProvider.overrideWith((ref) => _FailingActions(ref)),
          ],
          child: MaterialApp(
            theme: SynapseTheme.light,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showNoteTagPicker(context, 'probe'),
                  child: const Text('Open the picker'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open the picker'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('#kitchen'));
      await tester.pumpAndSettle();

      expect(find.textContaining(_FailingActions.message), findsOneWidget);
      expect(
        tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
        isFalse,
      );
      expect(await storedTags(database, 'probe'), isEmpty);
    });
  });

  group('accessibility', () {
    testWidgets('every control is named, reachable and at the tap target', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedPair(database);

      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await revealTags(tester);

      expectAnnounced(tester, rowAdd(), 'Add');
      expectMinimumTarget(tester, rowAdd());
      await expectFocusable(tester, rowAdd());

      await tester.tap(rowAdd());
      await tester.pumpAndSettle();

      final close = find.byTooltip('Close the tag picker');
      expectAnnounced(tester, close, 'Close the tag picker');
      expectMinimumTarget(tester, close);

      expectAnnounced(
        tester,
        find.descendant(of: searchField(), matching: find.byType(EditableText)),
        'Search or create a tag',
      );
      await expectFocusable(tester, searchField());

      expectAnnounced(tester, find.byType(CheckboxListTile), '#kitchen');
      expectMinimumTarget(tester, find.byType(CheckboxListTile));

      handle.dispose();
    });
  });
}

List<String> titles(WidgetTester tester) => [
  for (final element in find.byType(CheckboxListTile).evaluate())
    ((element.widget as CheckboxListTile).title! as Text).data!,
];
