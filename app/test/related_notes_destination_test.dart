library;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:synapse_app/app/destinations.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/repositories.dart';
import 'package:synapse_app/presentation/editor/note_editor_screen.dart';
import 'package:synapse_app/presentation/notebook/related_notes_region.dart';
import 'package:synapse_app/presentation/notebook/related_notes_screen.dart';
import 'package:synapse_app/presentation/notes/notes_screen.dart';

import 'related_notes_screen_test.dart'
    show
        NeverAnsweringPassagesRepository,
        UnreadablePassagesRepository,
        distantId,
        distantTitle,
        duplicateId,
        duplicateTitle,
        note,
        readBody,
        readId,
        readTitle,
        relatedBody,
        relatedId,
        relatedTitle,
        seedIndexed;
import 'support/test_harness.dart';

Finder screen() => find.byType(RelatedNotesScreen);

Finder region() => find.byType(RelatedNotesRegion);

Finder cards() =>
    find.descendant(of: screen(), matching: find.byType(NoteCard));

List<String> titles(WidgetTester tester) => [
  for (final card in tester.widgetList<NoteCard>(cards())) card.title,
];

Future<void> openRelated(
  WidgetTester tester,
  AppDatabase database,
  String id, {
  NoteRepository? repository,
}) async {
  await pumpApp(
    tester,
    database,
    initialLocation: '/notes/$id/related',
    repository: repository,
  );
  await tester.pumpAndSettle();
}

String locationOf(WidgetTester tester) =>
    GoRouter.of(tester.element(screen()))
        .routerDelegate
        .currentConfiguration
        .uri
        .toString();

class CountingPassagesRepository implements NoteRepository {
  CountingPassagesRepository(this.inner);

  final NoteRepository inner;

  int passageReads = 0;

  @override
  Future<Result<List<Note>>> listNotes() => inner.listNotes();

  @override
  Future<Result<Note>> getNote(String id) => inner.getNote(id);

  @override
  Future<Result<List<Chunk>>> pendingChunks({int limit = 64}) =>
      inner.pendingChunks(limit: limit);

  @override
  Future<Result<List<Chunk>>> embeddedChunks() {
    passageReads++;
    return inner.embeddedChunks();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('the address', () {
    testWidgets('a cold load opens the screen and names it in the bar', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedIndexed(container, [note(readId, readTitle, readBody)]);

      await openRelated(tester, database, readId);

      expect(screen(), findsOneWidget);

      expect(locationOf(tester), '/notes/$readId/related');

      expect(
        const RelatedNotesDestination(noteId: readId).location,
        locationOf(tester),
      );
      expect(find.byType(NoteEditorScreen), findsNothing);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Related notes'),
        ),
        findsOneWidget,
      );

      expect(tester.widget<RelatedNotesRegion>(region()).noteId, readId);
    });

    testWidgets('the bar\'s back control leaves a cold link on the list', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedIndexed(container, [note(readId, readTitle, readBody)]);

      await openRelated(tester, database, readId);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(screen(), findsNothing);
      expect(find.byType(NotesScreen), findsOneWidget);
    });
  });

  group('the note in the address decides the cards', () {
    testWidgets('the list is the one for the note in the address', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedIndexed(container, [
        note(readId, readTitle, readBody),
        note(relatedId, relatedTitle, relatedBody),
        note(duplicateId, duplicateTitle, readBody),
        note(distantId, distantTitle, 'Quarterly taxes are due in April.'),
      ]);

      await openRelated(tester, database, readId);

      expect(titles(tester), [duplicateTitle, relatedTitle]);
      expect(find.text(distantTitle), findsNothing);
      expect(titles(tester), isNot(contains(readTitle)));
    });

    testWidgets('opening another note first does not change the subject', (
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
      GoRouter.of(tester.element(find.byType(NoteEditorScreen)))
          .go('/notes/$relatedId/related');
      await tester.pumpAndSettle();

      expect(screen(), findsOneWidget);
      expect(tester.widget<RelatedNotesRegion>(region()).noteId, relatedId);

      expect(titles(tester), contains(readTitle));
      expect(titles(tester), isNot(contains(relatedTitle)));
    });

    testWidgets('the screen contains no query of its own', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedIndexed(container, [
        note(readId, readTitle, readBody),
        note(relatedId, relatedTitle, relatedBody),
      ]);
      final counting = CountingPassagesRepository(repositoryOf(container));

      await openRelated(tester, database, readId, repository: counting);

      expect(cards(), findsWidgets);

      expect(counting.passageReads, 1);
    });
  });

  group('the three states are visible on a cold load', () {
    testWidgets('loading says it is looking, and draws no card', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedIndexed(container, [note(readId, readTitle, readBody)]);

      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/$readId/related',
        repository: NeverAnsweringPassagesRepository(repositoryOf(container)),
      );

      expect(screen(), findsOneWidget);
      expect(find.text('Looking for related notes…'), findsOneWidget);
      expect(cards(), findsNothing);
    });

    testWidgets('failed says so rather than spinning forever', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedIndexed(container, [note(readId, readTitle, readBody)]);

      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/$readId/related',
        repository: UnreadablePassagesRepository(repositoryOf(container)),
      );
      await tester.pump(const Duration(milliseconds: 50));

      expect(screen(), findsOneWidget);
      expect(
        find.descendant(
          of: screen(),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsNothing,
      );
      expect(
        find.text('Could not read your notes. Restart the app.'),
        findsOneWidget,
      );
      expect(
        find.text('Nothing else in your notebook is close to this note yet.'),
        findsNothing,
      );
    });

    testWidgets('empty says nothing is close, and draws no card', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedIndexed(container, [
        note(readId, readTitle, readBody),
        note(distantId, distantTitle, 'Quarterly taxes are due in April.'),
      ]);

      await openRelated(tester, database, readId);

      expect(find.text('Related notes'), findsOneWidget);
      expect(
        find.text('Nothing else in your notebook is close to this note yet.'),
        findsOneWidget,
      );
      expect(cards(), findsNothing);
    });
  });

  group('the screen is named once', () {
    testWidgets('the bar carries the name, and each entry is its own node', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedIndexed(container, [
        note(readId, readTitle, readBody),
        note(relatedId, relatedTitle, relatedBody),
        note(duplicateId, duplicateTitle, readBody),
      ]);

      await openRelated(tester, database, readId);

      expect(find.bySemanticsLabel('Related notes'), findsOneWidget);

      final entry = find.widgetWithText(NoteCard, relatedTitle);
      final entryData = tester.getSemantics(entry).getSemanticsData();
      expect(entryData.label, relatedTitle);
      expect(entryData.hasAction(SemanticsAction.tap), isTrue);

      final duplicateData = tester
          .getSemantics(find.widgetWithText(NoteCard, duplicateTitle))
          .getSemanticsData();
      expect(duplicateData.label, '$duplicateTitle\n$nearDuplicateLabel');
      handle.dispose();
    });
  });
}
