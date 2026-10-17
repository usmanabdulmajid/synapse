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

Finder row() => find.byKey(relatedNotesRow);

String locationOf(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(RelatedNotesScreen)))
        .routerDelegate
        .currentConfiguration
        .last
        .matchedLocation;

void main() {
  group('the row is drawn only when there is something to open', () {
    testWidgets('no related notes: no row, no label, no chevron, no cards', (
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

      expect(row(), findsNothing);
      expect(find.text('Related notes'), findsNothing);
      expect(find.byIcon(LucideIcons.chevron_right), findsNothing);
      expect(find.byType(RelatedNotesRegion), findsNothing);
      expect(find.byType(NoteCard), findsNothing);
    });

    testWidgets(
      'one related note: the row, the label, a right chevron — no cards',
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

        expect(row(), findsOneWidget);

        final labels = tester
            .widgetList<Text>(
              find.descendant(of: row(), matching: find.byType(Text)),
            )
            .map((text) => text.data)
            .toList();
        expect(labels, ['Related notes']);

        expect(
          find.descendant(
            of: row(),
            matching: find.textContaining(RegExp(r'\d')),
          ),
          findsNothing,
        );

        final chevron = tester.widget<Icon>(
          find.descendant(of: row(), matching: find.byType(Icon)),
        );
        expect(chevron.icon, LucideIcons.chevron_right);

        expect(find.byType(RelatedNotesRegion), findsNothing);
        expect(find.byType(NoteCard), findsNothing);
      },
    );

    testWidgets('loading: the row is absent while the passages are read', (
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

      expect(row(), findsNothing);
      expect(find.text('Related notes'), findsNothing);
      expect(find.byType(RelatedNotesRegion), findsNothing);
    });

    testWidgets('failure: the row is absent when the index cannot be read', (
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

      expect(row(), findsNothing);
      expect(find.text('Related notes'), findsNothing);
      expect(find.byType(RelatedNotesRegion), findsNothing);
    });
  });

  group('the row opens the screen for the note it describes', () {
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
          find.descendant(of: row(), matching: find.text('Related notes')),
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
          find.descendant(of: row(), matching: find.text('Related notes')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(RelatedNotesScreen), findsOneWidget);

        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        expect(find.byType(RelatedNotesScreen), findsNothing);
        expect(row(), findsOneWidget);

        expect(bodyText(tester), typed);
      },
    );
  });

  group('the row is one announced control', () {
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

      final node = tester.getSemantics(row());
      final data = node.getSemanticsData();
      expect(data.label, 'Related notes');
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      expect(
        data.flagsCollection.isButton,
        isTrue,
        reason: 'the row is a control, not a label that happens to be tapable',
      );

      expect(
        node.childrenCount,
        0,
        reason: 'the chevron or the label announced itself as a second node',
      );
      expect(find.bySemanticsLabel('Related notes'), findsOneWidget);

      final size = tester.getSize(row());
      expect(
        size.height,
        greaterThanOrEqualTo(SynapseSizing.tapTargetMin),
        reason:
            'the row is ${size.height} tall, below the declared '
            '${SynapseSizing.tapTargetMin}',
      );
      expect(
        size.width,
        greaterThanOrEqualTo(SynapseSizing.tapTargetMin),
        reason:
            'the row is ${size.width} wide, below the declared '
            '${SynapseSizing.tapTargetMin}',
      );

      expect(
        size.width,
        tester.getSize(editorBodyField()).width,
        reason: 'the tappable box is narrower than the row it draws',
      );
      handle.dispose();
    });
  });
}
