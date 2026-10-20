library;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/presentation/editor/note_editor_screen.dart';
import 'package:synapse_app/presentation/notebook/related_notes_region.dart';
import 'package:synapse_app/presentation/notebook/related_notes_screen.dart';

import 'notes_flow_test.dart' show seedNote;
import 'related_notes_screen_test.dart'
    show
        NeverAnsweringPassagesRepository,
        UnreadablePassagesRepository,
        distantBody,
        distantId,
        distantTitle,
        note,
        readBody,
        readId,
        readTitle,
        relatedBody,
        relatedId,
        relatedTitle,
        seedIndexed;
import 'support/note_body.dart';
import 'support/test_harness.dart';

Finder button() => find.byKey(seeRelatedNotesButton);

String locationOf(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(RelatedNotesScreen)))
        .routerDelegate
        .currentConfiguration
        .last
        .matchedLocation;

const String buttonLabel = 'See related notes';

void main() {
  group('the button is drawn only when there is something to open', () {
    testWidgets('no related notes: no button, no label, no chevron, no cards', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);

      await seedIndexed(container, [
        note(distantId, distantTitle, distantBody),
        note(readId, readTitle, readBody),
      ]);

      await pumpApp(tester, database, initialLocation: '/notes/$distantId');
      await tester.pumpAndSettle();

      expect(button(), findsNothing);
      expect(find.text(buttonLabel), findsNothing);
      expect(find.byIcon(LucideIcons.chevron_right), findsNothing);
      expect(find.byType(RelatedNotesRegion), findsNothing);
      expect(find.byType(NoteCard), findsNothing);
    });

    testWidgets(
      'one related note: the button, that exact label, no chevron — no cards',
      (tester) async {
        final database = createTestDatabase();
        addTearDown(database.close);
        final container = createTestContainer(database);
        await seedIndexed(container, [
          note(readId, readTitle, readBody),
          note(relatedId, relatedTitle, relatedBody),
        ]);

        await pumpApp(tester, database, initialLocation: '/notes/$readId');
        await tester.pumpAndSettle();

        expect(button(), findsOneWidget);

        final labels = tester
            .widgetList<Text>(
              find.descendant(of: button(), matching: find.byType(Text)),
            )
            .map((text) => text.data)
            .toList();
        expect(labels, [buttonLabel]);

        expect(
          find.descendant(
            of: button(),
            matching: find.textContaining(RegExp(r'\d')),
          ),
          findsNothing,
        );

        expect(
          find.descendant(of: button(), matching: find.byType(Icon)),
          findsNothing,
        );

        expect(find.byType(RelatedNotesRegion), findsNothing);
        expect(find.byType(NoteCard), findsNothing);
      },
    );

    testWidgets('loading: the button is absent while the passages are read', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedNote(database, id: readId, title: readTitle, body: readBody);

      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/$readId',
        repository: NeverAnsweringPassagesRepository(repositoryOf(container)),
      );
      await tester.pump(const Duration(milliseconds: 50));

      expect(button(), findsNothing);
      expect(find.text(buttonLabel), findsNothing);
      expect(find.byType(RelatedNotesRegion), findsNothing);
    });

    testWidgets('failure: the button is absent when the index cannot be read', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedNote(database, id: readId, title: readTitle, body: readBody);

      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/$readId',
        repository: UnreadablePassagesRepository(repositoryOf(container)),
      );
      await tester.pump(const Duration(milliseconds: 50));

      expect(button(), findsNothing);
      expect(find.text(buttonLabel), findsNothing);
      expect(find.byType(RelatedNotesRegion), findsNothing);
    });
  });

  group('the button opens the screen for the note it describes', () {
    testWidgets(
      'the destination and the subject are the note the editor showed',
      (tester) async {
        final database = createTestDatabase();
        addTearDown(database.close);
        final container = createTestContainer(database);
        await seedIndexed(container, [
          note(readId, readTitle, readBody),
          note(relatedId, relatedTitle, relatedBody),
        ]);

        await pumpApp(tester, database, initialLocation: '/notes/$readId');
        await tester.pumpAndSettle();

        await tester.tap(
          find.descendant(of: button(), matching: find.text(buttonLabel)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(RelatedNotesScreen), findsOneWidget);
        expect(locationOf(tester), '/notes/$readId/related');

        expect(
          tester
              .widget<RelatedNotesRegion>(find.byType(RelatedNotesRegion))
              .noteId,
          readId,
        );

        expect(find.widgetWithText(NoteCard, relatedTitle), findsOneWidget);
        expect(find.byType(NoteCard), findsOneWidget);
      },
    );

    testWidgets(
      'going back leaves the text typed before the tap in the field',
      (tester) async {
        final database = createTestDatabase();
        addTearDown(database.close);
        final container = createTestContainer(database);
        await seedIndexed(container, [
          note(readId, readTitle, readBody),
          note(relatedId, relatedTitle, relatedBody),
        ]);

        await pumpApp(tester, database, initialLocation: '/notes/$readId');
        await tester.pumpAndSettle();

        const typed =
            'The kettle seam is the line to watch.\n'
            'A second line, typed before the tap.';
        await typeBody(tester, typed);
        expect(
          bodyText(tester),
          typed,
          reason:
              'the text must be in the field '
              'before the tap, or the round trip proves nothing',
        );

        await tester.tap(
          find.descendant(of: button(), matching: find.text(buttonLabel)),
        );
        await tester.pumpAndSettle();
        expect(find.byType(RelatedNotesScreen), findsOneWidget);

        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        expect(find.byType(RelatedNotesScreen), findsNothing);
        expect(button(), findsOneWidget);

        expect(bodyText(tester), typed);
      },
    );
  });

  group('the button is ink, not the accent', () {
    for (final brightness in Brightness.values) {
      testWidgets(
        'the label is the paper ink in the ${brightness.name} theme',
        (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          final database = createTestDatabase();
          addTearDown(database.close);
          final container = createTestContainer(database);
          await seedIndexed(container, [
            note(readId, readTitle, readBody),
            note(relatedId, relatedTitle, relatedBody),
          ]);

          await pumpApp(tester, database, initialLocation: '/notes/$readId');
          await tester.pumpAndSettle();

          final label = find.descendant(
            of: button(),
            matching: find.text(buttonLabel),
          );
          expect(label, findsOneWidget);

          final painted = DefaultTextStyle.of(tester.element(label))
              .style
              .color;
          expect(
            painted,
            SynapsePaperTone.neutral.ink,
            reason: 'the label is $painted, not the neutral paper ink',
          );
        },
      );
    }
  });

  group('the button is one announced control', () {
    testWidgets('one node, named, with a target at the declared floor', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedIndexed(container, [
        note(readId, readTitle, readBody),
        note(relatedId, relatedTitle, relatedBody),
      ]);

      await pumpApp(tester, database, initialLocation: '/notes/$readId');
      await tester.pumpAndSettle();

      final node = tester.getSemantics(button());
      final data = node.getSemanticsData();
      expect(data.label, buttonLabel);
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      expect(
        data.flagsCollection.isButton,
        isTrue,
        reason: 'the label is a control, not a sentence that happens to be red',
      );

      expect(
        node.childrenCount,
        0,
        reason: 'the label announced itself as a second node',
      );
      expect(find.bySemanticsLabel(buttonLabel), findsOneWidget);

      final size = tester.getSize(button());
      expect(
        size.height,
        greaterThanOrEqualTo(SynapseSizing.tapTargetMin),
        reason:
            'the button is ${size.height} tall, below the declared '
            '${SynapseSizing.tapTargetMin}',
      );
      expect(
        size.width,
        greaterThanOrEqualTo(SynapseSizing.tapTargetMin),
        reason:
            'the button is ${size.width} wide, below the declared '
            '${SynapseSizing.tapTargetMin}',
      );

      expect(
        size.width,
        lessThanOrEqualTo(tester.getSize(editorBodyField()).width),
        reason: 'the button is wider than the surface it sits on',
      );
      handle.dispose();
    });
  });
}
