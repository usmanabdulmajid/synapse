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

import 'notes_card_actions_test.dart' show RecordingNoteSharer, dragCardOnto;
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

Note note(String id, String title, String body, {String? paper}) => Note(
  id: id,
  title: title,
  body: body,
  updatedAt: DateTime(2026, 10, 3),
  createdAt: DateTime(2026, 10, 3),
  paper: paper,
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

Finder cardTitled(String title) => find.descendant(
  of: region(),
  matching: find.widgetWithText(NoteCard, title),
);

const String emptyNotice =
    'Nothing else in your notebook is close to this note yet.';

Future<void> pumpUntilRemoval(WidgetTester tester) async {
  final removal = find.descendant(
    of: region(),
    matching: find.byType(SizeTransition),
  );
  for (var frame = 0; frame < 120; frame++) {
    await tester.pump(const Duration(milliseconds: 16));
    if (removal.evaluate().isNotEmpty) return;
  }
  fail('the card never began its removal animation');
}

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

class CountingPassagesRepository implements NoteRepository {
  CountingPassagesRepository(this.inner);

  final NoteRepository inner;

  int passageReads = 0;

  @override
  Future<Result<List<Note>>> listNotes() => inner.listNotes();

  @override
  Future<Result<Note>> getNote(String id) => inner.getNote(id);

  @override
  Future<Result<void>> deleteNote(String id) => inner.deleteNote(id);

  @override
  Future<Result<Note>> saveNote(Note note) => inner.saveNote(note);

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

class NoteOmittedFromListRepository implements NoteRepository {
  NoteOmittedFromListRepository(this.inner, this.omittedId);

  final NoteRepository inner;

  final String omittedId;

  @override
  Future<Result<List<Note>>> listNotes() async {
    final result = await inner.listNotes();
    return result.map(
      (notes) => [
        for (final note in notes)
          if (note.id != omittedId) note,
      ],
    );
  }

  @override
  Future<Result<Note>> getNote(String id) => inner.getNote(id);

  @override
  Future<Result<List<Chunk>>> pendingChunks({int limit = 64}) =>
      inner.pendingChunks(limit: limit);

  @override
  Future<Result<List<Chunk>>> embeddedChunks() => inner.embeddedChunks();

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

  group('near-duplicates rank first inside the same region', () {
    testWidgets('the note written out twice is first and has no second line', (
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
      final cards = tester.widgetList<NoteCard>(regionCards()).toList();
      expect(cards, hasLength(2));
      expect(cards.every((card) => card.preview != null), isTrue);
      expect(
        cards.every((card) => card.subtitle == null),
        isTrue,
        reason: 'a preview card drew a source card\'s secondary line',
      );
      expect(find.text('Nearly the same as this note'), findsNothing);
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

      expect(entryData.label, startsWith(relatedTitle));
      expect(entryData.hasAction(SemanticsAction.tap), isTrue);
      expect(entryData.hasAction(SemanticsAction.longPress), isTrue);

      final duplicateData = tester
          .getSemantics(
            find.descendant(
              of: region(),
              matching: find.widgetWithText(NoteCard, duplicateTitle),
            ),
          )
          .getSemanticsData();
      expect(duplicateData.label, startsWith(duplicateTitle));
      expect(duplicateData.label, isNot(contains('Nearly the same')));

      expect(find.bySemanticsLabel('Related notes'), findsWidgets);
      handle.dispose();
    });
  });

  group('every related card is the shared note card', () {
    testWidgets('a preview, on the note\'s own paper, with the peel actions', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedIndexed(container, [
        note(readId, readTitle, readBody),
        note(relatedId, relatedTitle, relatedBody, paper: 'yellow'),
        note(duplicateId, duplicateTitle, readBody, paper: 'pink'),
      ]);

      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/$readId/related',
      );
      await tester.pumpAndSettle();

      expect(regionTitles(tester), [duplicateTitle, relatedTitle]);
      final cards = tester.widgetList<NoteCard>(regionCards()).toList();
      expect(cards.map((card) => card.title), [duplicateTitle, relatedTitle]);
      expect(
        cards.every((card) => card.preview != null),
        isTrue,
        reason: 'a related card is still a source card, not a note preview',
      );

      expect(cards[0].paper, SynapsePaperTone.pink);
      expect(cards[1].paper, SynapsePaperTone.yellow);
      expect(cards.every((card) => card.subtitle == null), isTrue);

      for (final card in cards) {
        expect(card.onTap, isNotNull);
        expect(card.onLongPress, isNotNull);
        expect(card.onDelete, isNotNull);
        expect(card.onShare, isNotNull);
      }

      expect(find.text(relatedId), findsNothing);
      expect(find.text(duplicateId), findsNothing);

      expect(regionTitles(tester), isNot(contains(readTitle)));
    });

    testWidgets('a note missing from the notebook is skipped, not placeheld', (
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

      final repository = NoteOmittedFromListRepository(
        repositoryOf(container),
        relatedId,
      );

      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/$readId/related',
        repository: repository,
      );
      await tester.pumpAndSettle();

      expect(cardTitled(relatedTitle), findsNothing);
      expect(find.text(relatedId), findsNothing);
      expect(regionTitles(tester), [duplicateTitle]);
    });
  });

  group('the peel deletes the related note, and the list animates it', () {
    testWidgets(
      'Delete deletes that note, animates it out, and re-runs the query',
      (tester) async {
        final database = createTestDatabase();
        addTearDown(database.close);
        final container = createTestContainer(database);
        await seedIndexed(container, [
          note(readId, readTitle, readBody),
          note(relatedId, relatedTitle, relatedBody),
          note(duplicateId, duplicateTitle, readBody),
        ]);
        final counting = CountingPassagesRepository(repositoryOf(container));

        await pumpApp(
          tester,
          database,
          initialLocation: '/notes/$readId/related',
          repository: counting,
        );
        await tester.pumpAndSettle();
        expect(regionTitles(tester), [duplicateTitle, relatedTitle]);
        expect(counting.passageReads, 1);

        await dragCardOnto(
          tester,
          cardTitled(relatedTitle),
          NoteCardAction.delete,
        );
        expect(find.text('Delete this note?'), findsOneWidget);
        expect(find.textContaining(relatedTitle), findsWidgets);

        await tester.tap(find.widgetWithText(FilledButton, 'Delete'));

        await pumpUntilRemoval(tester);
        expect(cardTitled(relatedTitle), findsOneWidget);

        await tester.pumpAndSettle();
        expect(cardTitled(relatedTitle), findsNothing);
        expect(regionTitles(tester), [duplicateTitle]);

        expect(
          (await repositoryOf(container).getNote(relatedId)).isErr,
          isTrue,
        );
        expect(
          (await repositoryOf(container).getNote(duplicateId)).isOk,
          isTrue,
        );
        expect((await repositoryOf(container).getNote(readId)).isOk, isTrue);

        expect(counting.passageReads, 2);
      },
    );

    testWidgets('cancelling the confirmation deletes nothing', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedIndexed(container, [
        note(readId, readTitle, readBody),
        note(relatedId, relatedTitle, relatedBody),
        note(duplicateId, duplicateTitle, readBody),
      ]);
      final counting = CountingPassagesRepository(repositoryOf(container));

      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/$readId/related',
        repository: counting,
      );
      await tester.pumpAndSettle();

      await dragCardOnto(
        tester,
        cardTitled(relatedTitle),
        NoteCardAction.delete,
      );
      expect(find.text('Delete this note?'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();

      expect(
        (await repositoryOf(container).getNote(relatedId)).isOk,
        isTrue,
        reason: 'cancelling the confirmation deleted the note anyway',
      );
      expect(cardTitled(relatedTitle), findsOneWidget);
      expect(regionTitles(tester), [duplicateTitle, relatedTitle]);

      expect(counting.passageReads, 1);
    });

    testWidgets('deleting the last related note shows the empty notice after', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedIndexed(container, [
        note(readId, readTitle, readBody),
        note(relatedId, relatedTitle, relatedBody),
      ]);

      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/$readId/related',
      );
      await tester.pumpAndSettle();
      expect(regionTitles(tester), [relatedTitle]);

      await dragCardOnto(
        tester,
        cardTitled(relatedTitle),
        NoteCardAction.delete,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));

      await pumpUntilRemoval(tester);
      expect(cardTitled(relatedTitle), findsOneWidget);
      expect(
        find.text(emptyNotice),
        findsNothing,
        reason: 'the empty state cut the last card\'s departure short',
      );

      await tester.pumpAndSettle();
      expect(cardTitled(relatedTitle), findsNothing);
      expect(regionTitles(tester), isEmpty);
      expect(find.text(emptyNotice), findsOneWidget);
    });

    testWidgets('Share hands over the related note and removes nothing', (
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
      final sharer = RecordingNoteSharer();

      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/$readId/related',
        noteSharer: sharer,
      );
      await tester.pumpAndSettle();

      await dragCardOnto(
        tester,
        cardTitled(relatedTitle),
        NoteCardAction.share,
      );

      expect(sharer.calls, hasLength(1));
      expect(sharer.calls.single.title, relatedTitle);
      expect(sharer.calls.single.body, relatedBody);

      expect(cardTitled(relatedTitle), findsOneWidget);
      expect((await repositoryOf(container).getNote(relatedId)).isOk, isTrue);
      expect(find.text('Delete this note?'), findsNothing);
    });
  });
}
