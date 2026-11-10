library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/presentation/editor/note_editing_toolbar.dart';
import 'package:synapse_app/presentation/editor/note_editor_screen.dart';
import 'package:synapse_app/presentation/notebook/note_tag_picker.dart';
import 'package:synapse_app/presentation/notebook/related_notes_region.dart';

import 'note_editor_toolbar_test.dart' show focusAndRaiseKeyboard;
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

const double _visibleBottom = 780 - 300;

Future<void> seedTags(
  AppDatabase database,
  String noteId,
  List<String> names,
) => repositoryOf(createTestContainer(database)).setTagsOn(noteId, names);

void main() {
  group('the note is the surface', () {
    testWidgets('a wide window keeps the note to a reading measure', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1200, 900);
      addTearDown(tester.view.reset);

      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'wide',
        title: 'Wide note',
        body: 'One line.',
      );
      await pumpApp(tester, database, initialLocation: '/notes/wide');
      await tester.pumpAndSettle();

      final title = tester.getRect(find.byType(TextField).first);
      expect(
        title.width,
        lessThanOrEqualTo(SynapseSizing.readingWidth),
        reason: 'the note stretched to the window instead of to a measure',
      );
      expect(
        title.width,
        closeTo(SynapseSizing.readingWidth, 0.5),
        reason: 'the note should take the full measure on a wide window',
      );

      final left = title.left;
      final right = 1200 - title.right;
      expect((left - right).abs(), lessThan(1));
    });

    testWidgets('a phone window still fills the page', (tester) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'phone', title: 'Phone note', body: 'One.');
      await pumpApp(tester, database, initialLocation: '/notes/phone');
      await tester.pumpAndSettle();

      final title = tester.getRect(find.byType(TextField).first);
      expect(
        title.width,
        closeTo(390 - 2 * SynapseSpacing.lg, 0.5),
        reason: 'the measure must not shrink a phone page',
      );
    });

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
        findsNothing,
        reason:
            'the embedding-pipeline status must not resurface in the editor',
      );
      expect(find.byTooltip('Close note'), findsOneWidget);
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

      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Tooltip &&
              ((widget.message?.contains('searchable by meaning') ?? false) ||
                  (widget.message?.contains('awaiting embedding') ?? false)),
        ),
        findsNothing,
        reason: 'the embedding-pipeline status must not resurface in the row',
      );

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

    expect(find.byKey(seeRelatedNotesButton), findsOneWidget);
    expect(find.byType(NoteCard), findsNothing);

    expect(find.byIcon(LucideIcons.chevron_right), findsNothing);
    expect(find.text('See related notes'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byKey(seeRelatedNotesButton),
        matching: find.text('See related notes'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(RelatedNotesRegion), findsOneWidget);
  });

  group('the bottom strip', () {
    Finder page() => find
        .ancestor(
          of: editorBodyField(),
          matching: find.byType(SingleChildScrollView),
        )
        .first;

    Finder strip() => find.byKey(noteEditorBottomStrip);
    Finder row() => find.byKey(noteEditorBottomStripRow);

    Future<void> seedWithBoth(WidgetTester tester, AppDatabase database) async {
      final container = createTestContainer(database);
      await seedNote(database, id: readId, title: readTitle, body: readBody);
      await seedTags(database, readId, const ['kitchen', 'home']);
      await seedIndexed(container, [
        note(relatedId, relatedTitle, relatedBody),
      ]);
      await pumpApp(tester, database, initialLocation: '/notes/$readId');
      await tester.pumpAndSettle();
    }

    void expectSideBySide(
      Rect countRect,
      Rect buttonRect,
      Rect band, {
      required String where,
    }) {
      for (final entry in [('count', countRect), ('button', buttonRect)]) {
        final (name, rect) = entry;
        expect(
          rect.top,
          greaterThanOrEqualTo(band.top),
          reason: 'the $name starts at ${rect.top} with $where at ${band.top}',
        );
        expect(
          rect.bottom,
          lessThanOrEqualTo(band.bottom),
          reason:
              'the $name ends at ${rect.bottom}, below $where at '
              '${band.bottom}',
        );
        expect(
          rect.left,
          greaterThanOrEqualTo(band.left),
          reason:
              'the $name starts at ${rect.left}, left of $where at '
              '${band.left}',
        );
        expect(
          rect.right,
          lessThanOrEqualTo(band.right),
          reason:
              'the $name ends at ${rect.right}, right of $where at '
              '${band.right}',
        );
      }
      expect(
        countRect.right,
        lessThanOrEqualTo(buttonRect.left),
        reason:
            'the count ends at ${countRect.right} and the button starts at '
            '${buttonRect.left}: they are not side by side in that order',
      );
      expect(
        countRect.top,
        lessThan(buttonRect.bottom),
        reason:
            'the count starts at ${countRect.top}, below the button\'s end at '
            '${buttonRect.bottom}: the two are stacked',
      );
      expect(
        buttonRect.top,
        lessThan(countRect.bottom),
        reason:
            'the button starts at ${buttonRect.top}, below the count\'s end at '
            '${countRect.bottom}: the two are stacked',
      );
    }

    testWidgets(
      'with the keyboard up the count and button are above the bar, in order',
      (tester) async {
        usePhoneScreen(tester);
        final database = createTestDatabase();
        addTearDown(database.close);
        await seedWithBoth(tester, database);

        final bodyTopBefore = tester.getRect(editorBodyField()).top;

        await focusAndRaiseKeyboard(tester);

        expect(
          strip(),
          findsOneWidget,
          reason: 'the strip is not drawn at all',
        );
        expect(
          row(),
          findsOneWidget,
          reason: 'the two pieces are not in one row',
        );
        expect(
          find.descendant(of: strip(), matching: find.byType(Wrap)),
          findsNothing,
          reason: 'a `Wrap` is the arrangement that lets them stack',
        );
        final count = find.text('2 tags');
        final button = find.byKey(seeRelatedNotesButton);
        final bar = find.byKey(noteEditingToolbar);
        expect(count, findsOneWidget);
        expect(button, findsOneWidget);
        expect(bar, findsOneWidget, reason: 'there is no bar to sit above');

        final stripRect = tester.getRect(strip());
        final countRect = tester.getRect(count);
        final buttonRect = tester.getRect(button);
        final barRect = tester.getRect(bar);
        final pageRect = tester.getRect(page());
        final bodyRect = tester.getRect(editorBodyField());

        expect(
          stripRect.bottom,
          barRect.top,
          reason:
              'the strip ends at ${stripRect.bottom} and the bar starts at '
              '${barRect.top}: there is a gap or an overlap between them',
        );
        expect(
          barRect.bottom,
          _visibleBottom,
          reason:
              'the bar ends at ${barRect.bottom}, not at the keyboard\'s top '
              'edge $_visibleBottom',
        );
        expect(
          pageRect.bottom,
          stripRect.top,
          reason:
              'the page ends at ${pageRect.bottom} but the strip starts at '
              '${stripRect.top}: the page is obscured or a gap was reserved',
        );

        expect(
          bodyRect.bottom,
          lessThanOrEqualTo(stripRect.top),
          reason:
              'the body ends at ${bodyRect.bottom}, below the strip\'s top at '
              '${stripRect.top}',
        );

        expect(
          bodyRect.top,
          bodyTopBefore,
          reason:
              'the body started at $bodyTopBefore with the keyboard down and '
              'starts at ${bodyRect.top} with it up',
        );

        expectSideBySide(countRect, buttonRect, stripRect, where: 'the strip');

        expect(
          find.descendant(of: page(), matching: count),
          findsNothing,
          reason: 'the tag count is drawn twice, once in the page',
        );
        expect(
          find.descendant(of: page(), matching: button),
          findsNothing,
          reason: 'the button is drawn twice, once in the page',
        );
      },
    );

    testWidgets(
      'the related button hugs its label, so its splash stays compact',
      (tester) async {
        usePhoneScreen(tester);
        final database = createTestDatabase();
        addTearDown(database.close);
        await seedWithBoth(tester, database);

        final stripRect = tester.getRect(strip());
        final countRect = tester.getRect(find.text('2 tags'));
        final buttonRect = tester.getRect(find.byKey(seeRelatedNotesButton));

        final remaining =
            stripRect.right -
            SynapseSpacing.lg -
            (countRect.right + SynapseSpacing.md);
        expect(
          buttonRect.width,
          lessThan(remaining),
          reason:
              'the button is ${buttonRect.width} wide with $remaining left in '
              'the row: it still fills the strip, and so does its splash',
        );
        expect(
          buttonRect.right,
          lessThan(stripRect.right - SynapseSpacing.lg),
          reason:
              'the button ends at ${buttonRect.right}, on the strip\'s right '
              'edge, so its splash reaches the edge',
        );
      },
    );

    testWidgets(
      'with the keyboard down the count and button are at the bottom, out of '
      'the page',
      (tester) async {
        usePhoneScreen(tester);
        final database = createTestDatabase();
        addTearDown(database.close);
        await seedWithBoth(tester, database);

        expect(
          strip(),
          findsOneWidget,
          reason: 'the strip left the tree with the keyboard down',
        );
        expect(row(), findsOneWidget);
        expect(
          find.descendant(of: strip(), matching: find.byType(Wrap)),
          findsNothing,
          reason: 'a `Wrap` is the arrangement that lets them stack',
        );

        final count = find.text('2 tags');
        final button = find.byKey(seeRelatedNotesButton);
        expect(count, findsOneWidget);
        expect(button, findsOneWidget);

        final countRect = tester.getRect(count);
        final buttonRect = tester.getRect(button);
        final bodyRect = tester.getRect(editorBodyField());
        final pageRect = tester.getRect(page());
        final stripRect = tester.getRect(strip());
        final screen = tester.view.physicalSize / tester.view.devicePixelRatio;

        expect(
          find.byKey(noteEditingToolbar),
          findsNothing,
          reason: 'the toolbar is drawn with the keyboard down',
        );
        expect(
          stripRect.bottom,
          screen.height,
          reason:
              'the strip ends at ${stripRect.bottom} on a '
              '${screen.height}-pixel screen rather than at its bottom',
        );
        expect(
          pageRect.bottom,
          stripRect.top,
          reason:
              'the page ends at ${pageRect.bottom} but the strip starts at '
              '${stripRect.top}: the page is obscured or a gap was reserved',
        );
        expect(
          bodyRect.bottom,
          lessThanOrEqualTo(stripRect.top),
          reason:
              'the body ends at ${bodyRect.bottom}, below the strip\'s top at '
              '${stripRect.top}',
        );

        expectSideBySide(countRect, buttonRect, stripRect, where: 'the strip');
        expect(
          find.descendant(of: page(), matching: count),
          findsNothing,
          reason: 'the tag count is still drawn in the page',
        );
        expect(
          find.descendant(of: page(), matching: button),
          findsNothing,
          reason: 'the button is still drawn in the page',
        );
      },
    );

    testWidgets('nothing to draw: the strip measures zero height', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);

      await seedNote(
        database,
        id: 'bare',
        title: 'No tags, no neighbours',
        body: 'A note with nothing to say about tags or related notes.',
      );

      await pumpApp(tester, database, initialLocation: '/notes/bare');
      await tester.pumpAndSettle();

      expect(find.text('0 tags'), findsNothing);
      expect(find.byKey(seeRelatedNotesButton), findsNothing);

      expect(strip(), findsOneWidget);
      expect(
        tester.getRect(strip()).height,
        0,
        reason:
            'an empty strip took ${tester.getRect(strip()).height} pixels: it '
            'is an empty bar, not nothing',
      );
      expect(
        find.descendant(of: strip(), matching: find.byType(Row)),
        findsNothing,
        reason: 'an empty strip still lays out a row',
      );
      final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
      expect(
        tester.getRect(page()).bottom,
        screen.height,
        reason:
            'the page ends at ${tester.getRect(page()).bottom} on a '
            '${screen.height}-pixel screen: the empty strip reserved a band',
      );

      await focusAndRaiseKeyboard(tester);
      expect(tester.getRect(strip()).height, 0);
      final pageBottom = tester.getRect(page()).bottom;
      final barTop = tester.getRect(find.byKey(noteEditingToolbar)).top;
      expect(
        pageBottom,
        barTop,
        reason:
            'the page ends at $pageBottom but the bar starts at $barTop: the '
            'empty strip took a band between them',
      );
    });

    for (final scale in const [2.0, 3.2]) {
      testWidgets(
        'at $scale× the row does not overflow and both pieces stay on screen',
        (tester) async {
          usePhoneScreen(tester);
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final database = createTestDatabase();
          addTearDown(database.close);
          await seedWithBoth(tester, database);

          final overflow = tester.takeException();

          final stripRect = tester.getRect(strip());
          final countRect = tester.getRect(find.text('2 tags'));
          final buttonRect = tester.getRect(find.byKey(seeRelatedNotesButton));
          final screen =
              tester.view.physicalSize / tester.view.devicePixelRatio;

          expect(
            overflow,
            isNull,
            reason: 'the strip\'s row overflowed at $scale×: $overflow',
          );
          expect(row(), findsOneWidget);
          expect(
            find.descendant(of: strip(), matching: find.byType(Wrap)),
            findsNothing,
            reason: 'the pieces were allowed to stack at $scale×',
          );

          expectSideBySide(
            countRect,
            buttonRect,
            stripRect,
            where: 'the strip',
          );
          for (final entry in [('count', countRect), ('button', buttonRect)]) {
            final (name, rect) = entry;
            expect(
              rect.left,
              greaterThanOrEqualTo(0),
              reason: 'the $name starts at ${rect.left} at $scale×',
            );
            expect(
              rect.right,
              lessThanOrEqualTo(screen.width),
              reason:
                  'the $name ends at ${rect.right} on a '
                  '${screen.width}-pixel screen at $scale×',
            );
            expect(
              rect.top,
              greaterThanOrEqualTo(0),
              reason: 'the $name starts at ${rect.top} at $scale×',
            );
            expect(
              rect.bottom,
              lessThanOrEqualTo(screen.height),
              reason:
                  'the $name ends at ${rect.bottom} on a '
                  '${screen.height}-pixel screen at $scale×',
            );
          }
        },
      );
    }

    testWidgets('a long note still scrolls with the strip and the bar up', (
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
      await seedTags(database, 'long', const ['kitchen']);

      await pumpApp(tester, database, initialLocation: '/notes/long');
      await focusAndRaiseKeyboard(tester);

      final page = Scrollable.of(tester.element(editorBodyField())).position;
      expect(
        page.maxScrollExtent,
        greaterThan(0),
        reason: 'the page has nothing to scroll with the strip and bar up',
      );
      expect(page.pixels, 0);

      page.jumpTo(page.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(
        page.pixels,
        page.maxScrollExtent,
        reason: 'the page did not move to a requested offset',
      );
      expect(
        page.pixels,
        greaterThan(0),
        reason: 'a long note must stay scrollable under the strip and the bar',
      );
    });
  });
}
