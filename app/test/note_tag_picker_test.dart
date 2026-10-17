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

Finder inSheet(Finder matching) =>
    find.descendant(of: find.byType(NoteTagPickerSheet), matching: matching);

Finder tagRow(String name) => find.byWidgetPredicate(
  (widget) =>
      widget is ListTile &&
      widget.title is Text &&
      (widget.title! as Text).data == '#$name',
);

Finder removeControl(String name) => find.byTooltip('Remove #$name');

Finder removeControls() => find.byWidgetPredicate(
  (widget) =>
      widget is Tooltip && (widget.message?.startsWith('Remove #') ?? false),
);

Finder tagRows() => find.byWidgetPredicate(
  (widget) =>
      widget is ListTile &&
      widget.title is Text &&
      ((widget.title! as Text).data?.startsWith('#') ?? false),
);

Finder anyCheckbox() => find.byWidgetPredicate(
  (widget) => widget is Checkbox || widget is CheckboxListTile,
);

Future<void> openFromToolbar(WidgetTester tester) async {
  addTearDown(tester.view.reset);
  await focusAndRaiseKeyboard(tester);

  await tester.ensureVisible(toolbarKey('Tags'));
  await tester.pumpAndSettle();
  await tester.tap(toolbarKey('Tags'));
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
    testWidgets('the toolbar Tags key opens the picker, and dismisses it', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'A note with no tags.',
      );

      await pumpApp(tester, database, initialLocation: '/notes/probe');

      expect(find.text('Add tags'), findsNothing);
      expect(find.widgetWithText(TextButton, 'Add'), findsNothing);

      await openFromToolbar(tester);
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

      await tester.ensureVisible(toolbarKey('Tags'));
      await tester.pumpAndSettle();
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

  group('the tile is a #tag row and a remove control', () {
    testWidgets('no checkbox exists in the sheet', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedPair(database);
      await seedTags(database, 'probe', ['kitchen']);

      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await openFromToolbar(tester);

      expect(inSheet(tagRow('kitchen')), findsOneWidget);
      expect(
        inSheet(anyCheckbox()),
        findsNothing,
        reason: 'the sheet is rows of #tag, not a list of tick boxes',
      );
    });

    testWidgets('each tile is #name and the remove control trails it', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedPair(database);
      await seedTags(database, 'probe', ['kitchen']);

      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await openFromToolbar(tester);

      final row = inSheet(tagRow('kitchen'));
      expect(row, findsOneWidget);
      expect(
        find.descendant(of: row, matching: find.text('#kitchen')),
        findsOneWidget,
        reason: 'the tile text is the tag name with one hash',
      );

      final control = inSheet(removeControl('kitchen'));
      expect(control, findsOneWidget);

      final rowRect = tester.getRect(row);
      final controlRect = tester.getRect(control);
      expect(
        (rowRect.right - controlRect.right).abs(),
        lessThanOrEqualTo(0.5),
        reason:
            'the remove control is inset by '
            '${rowRect.right - controlRect.right}, not at the far right',
      );

      expectMinimumTarget(tester, control);
      expect(
        tester.getSize(control).width,
        greaterThanOrEqualTo(SynapseSizing.tapTargetMin),
      );
      expect(
        tester.getSize(control).height,
        greaterThanOrEqualTo(SynapseSizing.tapTargetMin),
      );

      final glyph = find.descendant(
        of: control,
        matching: find.byIcon(LucideIcons.minus),
      );
      expect(glyph, findsOneWidget);
      expect(tester.widget<Icon>(glyph).size, SynapseSizing.glyphSm);
      expect(
        find.descendant(of: row, matching: find.byType(Icon)),
        findsOneWidget,
      );

      expect(
        tester.getSize(row).height,
        SynapseSizing.tapTargetMin,
        reason: 'the row grew past the declared tap target',
      );
    });

    testWidgets('only this note\'s tags are listed, and each carries the '
        'control', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'probe', title: 'Probe', body: 'A note.');
      await seedNote(database, id: 'other', title: 'Other', body: 'Another.');
      await seedNote(database, id: 'third', title: 'Third', body: 'A third.');
      await seedTags(database, 'probe', ['kitchen', 'garden']);

      await seedTags(database, 'third', ['home', 'garage']);

      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await openFromToolbar(tester);

      expect(titles(tester), ['#garden', '#kitchen']);
      expect(inSheet(tagRow('home')), findsNothing);
      expect(inSheet(tagRow('garage')), findsNothing);
      expect(inSheet(removeControl('home')), findsNothing);
      expect(inSheet(removeControl('garage')), findsNothing);
      expect(inSheet(anyCheckbox()), findsNothing);

      expect(inSheet(tagRows()), findsNWidgets(2));
      expect(
        inSheet(removeControls()),
        findsNWidgets(inSheet(tagRows()).evaluate().length),
      );
    });

    testWidgets('the control is red on red, at the declared target', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedPair(database);
      await seedTags(database, 'probe', ['kitchen']);

      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await openFromToolbar(tester);

      final control = inSheet(removeControl('kitchen'));
      expectMinimumTarget(tester, control);
      expect(
        tester.getSize(control).width,
        greaterThanOrEqualTo(SynapseSizing.tapTargetMin),
      );
      expect(
        tester.getSize(control).height,
        greaterThanOrEqualTo(SynapseSizing.tapTargetMin),
      );

      final colors = Theme.of(tester.element(control))
          .extension<SynapseColors>()!;
      final mark = tester.widget<Container>(
        find.descendant(of: control, matching: find.byType(Container)),
      );
      expect(mark.constraints?.maxWidth, SynapseSizing.controlSm);
      final decoration = mark.decoration! as BoxDecoration;
      expect(decoration.shape, BoxShape.circle);
      expect(decoration.color, colors.surfaceSoft);
      expect(decoration.border, isA<Border>());
      final border = decoration.border! as Border;
      expect(border.top.color, colors.error);
      expect(border.top.width, 1, reason: 'a one-pixel outline, not a fill');

      final glyph = tester.widget<Icon>(
        find.descendant(of: control, matching: find.byIcon(LucideIcons.minus)),
      );
      expect(glyph.color, colors.error);
      expect(glyph.size, SynapseSizing.glyphSm);
    });
  });

  group('the picker writes through', () {
    testWidgets('a listed tag is on the note, and tapping its row does not '
        'detach it', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedPair(database);
      await seedTags(database, 'probe', ['kitchen']);

      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await openFromToolbar(tester);

      expect(await storedTags(database, 'probe'), ['kitchen']);
      expect(inSheet(tagRow('kitchen')), findsOneWidget);
      expect(inSheet(removeControl('kitchen')), findsOneWidget);

      await tester.tap(inSheet(find.text('#kitchen')));
      await settleWrite(tester);
      expect(await storedTags(database, 'probe'), ['kitchen']);
      expect(inSheet(removeControl('kitchen')), findsOneWidget);
      expect(await storedCollection(database), ['kitchen']);
    });

    testWidgets('the remove control detaches a tag on this note only', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedPair(database);
      await seedTags(database, 'probe', ['kitchen']);

      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await openFromToolbar(tester);

      await tester.tap(inSheet(removeControl('kitchen')));
      await settleWrite(tester);

      expect(await storedTags(database, 'probe'), isEmpty);

      expect(await storedTags(database, 'other'), ['kitchen']);
      expect(await storedCollection(database), ['kitchen']);

      expect(inSheet(tagRow('kitchen')), findsNothing);
      expect(inSheet(removeControl('kitchen')), findsNothing);
    });

    testWidgets('a tag carried only by another note is absent, with no control '
        'to tap', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedPair(database);

      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await openFromToolbar(tester);

      expect(inSheet(tagRow('kitchen')), findsNothing);
      expect(inSheet(removeControl('kitchen')), findsNothing);
      expect(inSheet(tagRows()), findsNothing);
      expect(
        find.textContaining('No tags on this note yet'),
        findsOneWidget,
        reason: 'a note with no tags says so, and lists no rows',
      );

      expect(await storedTags(database, 'probe'), isEmpty);
      expect(await storedTags(database, 'other'), ['kitchen']);
      expect(await storedCollection(database), ['kitchen']);
    });

    testWidgets('the last holder detaches and the name leaves the collection', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'probe', title: 'Probe', body: 'A note.');
      await seedTags(database, 'probe', ['kitchen']);

      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await openFromToolbar(tester);
      expect(inSheet(removeControl('kitchen')), findsOneWidget);

      await tester.tap(inSheet(removeControl('kitchen')));
      await settleWrite(tester);

      expect(await storedTags(database, 'probe'), isEmpty);
      expect(await storedCollection(database), isEmpty);

      expect(inSheet(tagRow('kitchen')), findsNothing);
      expect(inSheet(anyCheckbox()), findsNothing);
    });

    testWidgets('search narrows this note\'s tags, and create attaches an '
        'existing name', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'probe', title: 'Probe', body: 'A note.');
      await seedNote(database, id: 'other', title: 'Other', body: 'Another.');
      await seedTags(database, 'probe', ['garden', 'kitchen', 'garage']);

      await seedTags(database, 'other', ['attic']);

      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await openFromToolbar(tester);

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

      await tester.tap(find.text('Create #attic'));
      await settleWrite(tester);
      expect(await storedTags(database, 'probe'), [
        'attic',
        'garage',
        'garden',
        'kitchen',
      ]);
      expect(await storedCollection(database), [
        'attic',
        'garage',
        'garden',
        'kitchen',
      ]);

      expect(await storedTags(database, 'other'), ['attic']);

      expect(inSheet(tagRow('attic')), findsOneWidget);
    });

    testWidgets('a name differing only by case or space makes no second tag', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'probe', title: 'Probe', body: 'A note.');

      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await openFromToolbar(tester);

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
        inSheet(removeControl('tea')),
        findsOneWidget,
        reason: 'the note carries the tag the reader just made',
      );
      expect(inSheet(anyCheckbox()), findsNothing);

      await tester.tap(inSheet(removeControl('tea')));
      await settleWrite(tester);
      expect(await storedTags(database, 'probe'), isEmpty);
      expect(await storedCollection(database), isEmpty);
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
      await openFromToolbar(tester);

      expect(find.byType(CheckboxListTile), findsNothing);
      expect(
        find.textContaining('No tags on this note yet'),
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

      expect(tagRow('kitchen'), findsNothing);
      expect(removeControl('kitchen'), findsNothing);
      expect(find.textContaining('No tags on this note yet'), findsOneWidget);
    });

    testWidgets('a failed removal is reported and changes nothing', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedPair(database);
      await seedTags(database, 'probe', ['kitchen']);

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

      await tester.tap(removeControl('kitchen'));
      await tester.pumpAndSettle();

      expect(find.textContaining(_FailingActions.message), findsOneWidget);
      expect(removeControl('kitchen'), findsOneWidget);
      expect(await storedTags(database, 'probe'), ['kitchen']);
      expect(await storedCollection(database), ['kitchen']);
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

      await seedTags(database, 'probe', ['kitchen']);

      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await focusAndRaiseKeyboard(tester);

      expectAnnounced(tester, toolbarKey('Tags'), 'Tags');
      expectMinimumTarget(tester, toolbarKey('Tags'));

      await tester.ensureVisible(toolbarKey('Tags'));

      await tester.pumpAndSettle();

      await tester.tap(toolbarKey('Tags'));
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

      expect(
        find.descendant(of: tagRow('kitchen'), matching: find.text('#kitchen')),
        findsOneWidget,
      );
      expectMinimumTarget(tester, tagRow('kitchen'));
      final remove = removeControl('kitchen');
      expectAnnounced(tester, remove, 'Remove #kitchen');
      expectMinimumTarget(tester, remove);

      handle.dispose();
    });
  });
}

List<String> titles(WidgetTester tester) => [
  for (final element in inSheet(
    find.byWidgetPredicate(
      (widget) =>
          widget is ListTile &&
          widget.title is Text &&
          ((widget.title! as Text).data?.startsWith('#') ?? false),
    ),
  ).evaluate())
    ((element.widget as ListTile).title! as Text).data!,
];
