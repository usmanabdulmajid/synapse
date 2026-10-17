library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/presentation/editor/note_editor_screen.dart';
import 'package:synapse_app/presentation/notebook/note_tag_picker.dart';
import 'package:synapse_app/presentation/notebook/related_notes_region.dart';

import 'notes_flow_test.dart' show editorBodyField, locationOf, seedNote;
import 'related_notes_screen_test.dart'
    show
        note,
        readBody,
        readId,
        readTitle,
        relatedBody,
        relatedId,
        relatedTitle,
        seedIndexed;
import 'support/test_harness.dart';

Rect bodyFieldRect(WidgetTester tester) => tester.getRect(editorBodyField());

void usePhoneScreen(WidgetTester tester) {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(390 * 3, 780 * 3);
  addTearDown(tester.view.reset);
}

Future<void> seedTags(
  AppDatabase database,
  String noteId,
  List<String> names,
) => repositoryOf(createTestContainer(database)).setTagsOn(noteId, names);

void main() {
  group('the note is the surface', () {
    testWidgets('a long note is not capped and the page is what scrolls', (
      tester,
    ) async {
      usePhoneScreen(tester);

      final body = List.generate(
        40,
        (i) => 'Line ${i + 1} of a note that is far too long to fit.',
      ).join('\n');

      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'long', title: 'Long note', body: body);

      await pumpApp(tester, database, initialLocation: '/notes/long');

      final field = bodyFieldRect(tester);
      expect(
        field.height,
        greaterThan(152),
        reason:
            'the note was capped at SynapseSizing.noteMax = 152 logical '
            'pixels; a 40-line note must now be as tall as its text, and it '
            'measured ${field.height}',
      );

      final page = Scrollable.of(tester.element(editorBodyField())).position;
      expect(
        page.maxScrollExtent,
        greaterThan(0),
        reason:
            'the body grows with the note, so the page — not a box inside it — '
            'is what scrolls; this page has nothing to scroll',
      );
    });

    testWidgets('an empty note still offers a tap target for the body', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'empty', title: 'Empty', body: '');

      await pumpApp(tester, database, initialLocation: '/notes/empty');

      expect(
        bodyFieldRect(tester).height,
        greaterThanOrEqualTo(SynapseSizing.tapTargetMin),
        reason:
            'a body that grew with its content would be zero-height with no '
            'content, and a field with nothing to hit is unreachable however '
            'well it is named',
      );
    });
  });

  group('the top bar', () {
    testWidgets('names no note and closes from a route with nothing below it', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'Deep link target.',
      );

      await pumpApp(tester, database, initialLocation: '/notes/probe');

      final bar = tester.widget<AppBar>(find.byType(AppBar));
      expect(
        bar.title,
        isNull,
        reason:
            'the title field is the note\'s name; the bar used to name the '
            'mode ("Edit note", "Untitled note") and went stale while typing',
      );

      final close = find.byTooltip('Close note');
      expect(
        close,
        findsOneWidget,
        reason:
            'the bar must draw its way out on every route that draws the bar',
      );
      expect(
        tester
            .widget<IconButton>(
              find.byWidgetPredicate(
                (widget) =>
                    widget is IconButton && widget.tooltip == 'Close note',
              ),
            )
            .onPressed,
        isNotNull,
        reason: 'a control drawn but disabled is not reachable',
      );

      await tester.tap(close);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(
        locationOf(tester),
        '/notes',
        reason:
            'close leads to the list, which is where a note with no page '
            'below it belongs',
      );
    });

    testWidgets('keeps Delete and Read in the overflow, named visibly', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'Menu target.',
      );

      await pumpApp(tester, database, initialLocation: '/notes/probe');

      final overflow = find.byTooltip('More note actions');
      expect(overflow, findsOneWidget);
      await tester.tap(overflow);
      await tester.pumpAndSettle();

      expect(find.text('Read note'), findsOneWidget);
      expect(find.text('Delete note'), findsOneWidget);

      await tester.tap(find.text('Read note'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('More note actions'));
      await tester.pumpAndSettle();
      expect(find.text('Edit note'), findsOneWidget);
      expect(find.text('Read note'), findsNothing);
    });
  });

  group('the metadata row', () {
    testWidgets('shows nothing where the tag summary was when there are none', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'A note with no tags and no images.',
      );

      await pumpApp(tester, database, initialLocation: '/notes/probe');

      expect(find.text('Add tags'), findsNothing);
      expect(find.text('No images'), findsNothing);
      expect(find.textContaining(RegExp(r'^\d+ tags?$')), findsNothing);
      expect(
        find.byType(NoteTagPickerSheet),
        findsNothing,
        reason: 'the row must not open the tag picker on its own',
      );

      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Tooltip &&
              ((widget.message?.contains('searchable by meaning') ?? false) ||
                  (widget.message?.contains('awaiting embedding') ?? false)),
        ),
        findsOneWidget,
        reason:
            'the tagging test is otherwise indistinguishable from a blank row',
      );
    });

    testWidgets('shows a count when the note has tags, and is not a control', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'A note with two tags.',
      );
      await seedTags(database, 'probe', ['kitchen', 'home']);

      await pumpApp(tester, database, initialLocation: '/notes/probe');

      expect(find.text('2 tags'), findsOneWidget);
      expect(find.text('Add tags'), findsNothing);

      await tester.tap(find.text('2 tags'));
      await tester.pumpAndSettle();
      expect(find.text('#kitchen'), findsNothing);
      expect(find.text('#home'), findsNothing);
      expect(find.text('Add'), findsNothing);
      expect(find.byType(NoteTagPickerSheet), findsNothing);
    });

    testWidgets('uses the singular for one tag', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'A note with one tag.',
      );
      await seedTags(database, 'probe', ['kitchen']);

      await pumpApp(tester, database, initialLocation: '/notes/probe');

      expect(find.text('1 tag'), findsOneWidget);
      expect(find.text('1 tags'), findsNothing);
    });
  });

  testWidgets('related notes leave the writing flow and open on request', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final container = createTestContainer(database);

    await seedIndexed(container, [
      note(readId, readTitle, readBody),
      note(relatedId, relatedTitle, relatedBody),
    ]);

    await pumpApp(tester, database, initialLocation: '/notes/$readId');
    await tester.pumpAndSettle();

    expect(
      find.byType(RelatedNotesRegion),
      findsNothing,
      reason:
          'a region that is always in the writing flow is what this ticket '
          'removes',
    );

    expect(find.byKey(relatedNotesRow), findsOneWidget);
    expect(find.byType(NoteCard), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byKey(relatedNotesRow),
        matching: find.text('Related notes'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(RelatedNotesRegion), findsOneWidget);
  });
}
