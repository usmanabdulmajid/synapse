library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:synapse_app/presentation/shell/home_screen.dart';
import 'package:synapse_app/presentation/editor/note_editor_screen.dart';
import 'package:synapse_app/presentation/notebook/related_notes_region.dart';
import 'package:synapse_app/presentation/notebook/related_notes_screen.dart';
import 'package:synapse_app/core/failure.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/indexer.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/repositories.dart';
import 'package:synapse_app/injection.dart';
import 'package:synapse_app/presentation/notebook/related_notes_providers.dart';

import 'support/note_body.dart';
import 'support/test_harness.dart';

const readId = 'read';
const readTitle = 'Kettle care';
const readBody =
    'The kettle must not be filled past its seam. Overfilling it makes the '
    'lid drip onto the counter.';

const relatedId = 'related';
const relatedTitle = 'Kettle notes';
const relatedBody =
    'The kettle should never be filled above its seam, or the lid will drip '
    'onto the counter.';

const duplicateId = 'copy';
const duplicateTitle = 'Kettle care (copy)';

const distantId = 'taxes';
const distantTitle = 'Quarterly taxes';
const distantBody =
    'Quarterly taxes are due in April. The accountant emails a reminder two '
    'weeks before.';

Note note(String id, String title, String body) => Note(
  id: id,
  title: title,
  body: body,
  updatedAt: DateTime(2026, 10, 3),
  createdAt: DateTime(2026, 10, 3),
);

Future<void> seedIndexed(ProviderContainer container, List<Note> notes) async {
  final repository = repositoryOf(container);
  for (final seeded in notes) {
    await repository.saveNote(seeded);
  }
  await NoteIndexer(
    repository: repository,
    embedder: container.read(activeEmbeddingProviderProvider),
    vectorSearch: container.read(vectorSearchProvider),
  ).indexPending();
}

Future<void> revealRelatedNotes(WidgetTester tester) async {
  await tester.tap(find.byKey(seeRelatedNotesButton));
  await tester.pumpAndSettle();
  expect(
    find.byType(RelatedNotesScreen),
    findsOneWidget,
    reason:
        'the button did not open the screen, so the rest of this file would '
        'be asserting about the editor',
  );
}

Finder region() => find.byType(RelatedNotesRegion);

Finder regionCards() =>
    find.descendant(of: region(), matching: find.byType(NoteCard));

List<String> regionTitles(WidgetTester tester) => [
  for (final card in tester.widgetList<NoteCard>(regionCards())) card.title,
];

String locationOf(WidgetTester tester) {
  final anchor = find.byType(HomeScreen).evaluate().isNotEmpty
      ? find.byType(HomeScreen)
      : find.byType(NoteEditorScreen).evaluate().isNotEmpty
      ? find.byType(NoteEditorScreen)
      : find.byType(RelatedNotesScreen);
  return GoRouter.of(tester.element(anchor))
      .routerDelegate
      .currentConfiguration
      .last
      .matchedLocation;
}

class UnreadablePassagesRepository implements NoteRepository {
  UnreadablePassagesRepository(this.inner);

  final NoteRepository inner;

  @override
  Future<Result<List<Note>>> listNotes() => inner.listNotes();

  @override
  Future<Result<Note>> getNote(String id) => inner.getNote(id);

  @override
  Future<Result<List<Chunk>>> pendingChunks({int limit = 64}) =>
      inner.pendingChunks(limit: limit);

  @override
  Future<Result<List<Chunk>>> embeddedChunks() async =>
      const Err(StorageFailure('the passages could not be read'));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class NeverAnsweringPassagesRepository implements NoteRepository {
  NeverAnsweringPassagesRepository(this.inner);

  final NoteRepository inner;

  final Completer<void> _never = Completer<void>();

  @override
  Future<Result<List<Note>>> listNotes() => inner.listNotes();

  @override
  Future<Result<Note>> getNote(String id) => inner.getNote(id);

  @override
  Future<Result<List<Chunk>>> pendingChunks({int limit = 64}) =>
      inner.pendingChunks(limit: limit);

  @override
  Future<Result<List<Chunk>>> embeddedChunks() async {
    await _never.future;
    return const Ok(<Chunk>[]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('the index the related notes come from', () {
    test('is the same instance the answer flow and the search use', () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);

      final related = container.read(relatedNotesUseCaseProvider).vectorSearch;
      final search = container.read(passageSearchProvider).vectorSearch;
      final ask = (await container.read(askQuestionProvider.future))
          .vectorSearch;

      expect(identical(related, search), isTrue);
      expect(identical(related, ask), isTrue);
    });
  });

  group('reading a note shows the notes close to it', () {
    testWidgets('the close notes are listed and the distant one is not', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedIndexed(container, [
        note(readId, readTitle, readBody),
        note(relatedId, relatedTitle, relatedBody),
        note(duplicateId, duplicateTitle, readBody),
        note(distantId, distantTitle, distantBody),
      ]);

      await pumpApp(tester, database, initialLocation: '/notes/$readId');
      await revealRelatedNotes(tester);

      expect(region(), findsOneWidget);

      expect(regionTitles(tester), [duplicateTitle, relatedTitle]);
      expect(find.text(distantTitle), findsNothing);

      expect(regionTitles(tester), isNot(contains(readTitle)));
    });

    testWidgets('each entry opens its own note at its own address', (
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
      await revealRelatedNotes(tester);

      expect(locationOf(tester), '/notes/$readId/related');

      final entry = find.descendant(
        of: region(),
        matching: find.widgetWithText(NoteCard, relatedTitle),
      );

      await tester.ensureVisible(entry);
      await tester.pumpAndSettle();
      await tester.tap(entry);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(locationOf(tester), '/notes/$relatedId');

      expect(bodyText(tester), isNot(readBody));
      expect(bodyText(tester), relatedBody);
    });

    testWidgets('the list is the same on a second read of the same note', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);

      await seedIndexed(container, [
        note(readId, readTitle, readBody),
        note(relatedId, relatedTitle, relatedBody),
        note(duplicateId, duplicateTitle, readBody),
      ]);

      await pumpApp(tester, database, initialLocation: '/notes/$readId');
      await revealRelatedNotes(tester);
      final first = regionTitles(tester);
      expect(first, isNotEmpty);

      final element = tester.element(region());
      ProviderScope.containerOf(
        element,
        listen: false,
      ).invalidate(relatedNotesProvider(readId));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(regionTitles(tester), first);
    });
  });

  group('a note with nothing close says so', () {
    testWidgets('the region is not an empty box', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);

      await seedIndexed(container, [
        note(distantId, distantTitle, distantBody),
        note(readId, readTitle, readBody),
      ]);

      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/$distantId/related',
      );

      expect(region(), findsOneWidget);
      expect(
        find.text('Nothing else in your notebook is close to this note yet.'),
        findsOneWidget,
      );
      expect(regionCards(), findsNothing);
    });

    testWidgets('loading is a notice while the passages are read', (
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

      expect(region(), findsOneWidget);
      expect(find.text('Looking for related notes…'), findsOneWidget);
      expect(regionCards(), findsNothing);
    });

    testWidgets('a broken index is shown, not a spinner forever', (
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
        repository: UnreadablePassagesRepository(repositoryOf(container)),
      );

      expect(region(), findsOneWidget);
      expect(
        find.descendant(
          of: region(),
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
  });

  group('near-duplicates are marked inside the same region', () {
    testWidgets('the note written out twice carries the marking', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedIndexed(container, [
        note(readId, readTitle, readBody),
        note(relatedId, relatedTitle, relatedBody),
        note(duplicateId, duplicateTitle, readBody),
      ]);

      await pumpApp(tester, database, initialLocation: '/notes/$readId');
      await revealRelatedNotes(tester);

      expect(regionTitles(tester), [duplicateTitle, relatedTitle]);
      expect(find.text(nearDuplicateLabel), findsOneWidget);
      expect(
        find.descendant(
          of: find.widgetWithText(NoteCard, duplicateTitle),
          matching: find.text(nearDuplicateLabel),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.widgetWithText(NoteCard, relatedTitle),
          matching: find.text(nearDuplicateLabel),
        ),
        findsNothing,
      );
    });
  });

  group('the region is on the note screen only', () {
    testWidgets('the search results do not carry it', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedIndexed(container, [
        note(readId, readTitle, readBody),
        note(relatedId, relatedTitle, relatedBody),
      ]);

      await pumpApp(tester, database);
      await tester.tap(find.byTooltip('Search'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.enterText(
        find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.labelText == 'Search your notes',
        ),
        'kettle',
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(NoteCard), findsWidgets);
      expect(region(), findsNothing);
      expect(find.text('Related notes'), findsNothing);
    });
  });

  group('the region is announced through its entries', () {
    testWidgets('each entry is its own node, and the region adds no name', (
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

      await pumpApp(tester, database, initialLocation: '/notes/$readId');
      await revealRelatedNotes(tester);

      expect(
        find.descendant(
          of: region(),
          matching: find.bySemanticsLabel('Related notes'),
        ),
        findsNothing,
      );

      final entry = find.descendant(
        of: region(),
        matching: find.widgetWithText(NoteCard, relatedTitle),
      );
      final entryData = tester.getSemantics(entry).getSemanticsData();
      expect(entryData.label, relatedTitle);
      expect(entryData.hasAction(SemanticsAction.tap), isTrue);

      final duplicateData = tester
          .getSemantics(
            find.descendant(
              of: region(),
              matching: find.widgetWithText(NoteCard, duplicateTitle),
            ),
          )
          .getSemanticsData();
      expect(duplicateData.label, '$duplicateTitle\n$nearDuplicateLabel');

      expect(find.bySemanticsLabel('Related notes'), findsWidgets);
      handle.dispose();
    });
  });
}
