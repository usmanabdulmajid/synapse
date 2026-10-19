library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

import 'notes_card_actions_test.dart' show dragCardOnto;
import 'notes_flow_test.dart' show repositoryFor, seedNote;
import 'notes_search_test.dart' show openSearch, resultCards, type;
import 'related_notes_screen_test.dart' as related;
import 'support/list_animation.dart';
import 'support/test_harness.dart';

void expectSharedCards(WidgetTester tester, Finder cards) {
  expect(cards, findsWidgets);
  for (final card in tester.widgetList<NoteCard>(cards)) {
    expect(
      card.preview,
      isNotNull,
      reason: '"${card.title}" is drawn as a source card, not a note preview',
    );
    expect(
      card.paper,
      isNotNull,
      reason: '"${card.title}" has no paper: it is not a note card',
    );
  }

  expect(
    find.descendant(of: cards, matching: find.byKey(noteCardGestureKey)),
    findsWidgets,
  );
}

void main() {
  group('all three screens draw the shared note card', () {
    testWidgets('the notes list', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'The spare key is under the third flowerpot.',
      );

      await pumpApp(tester, database);
      expectSharedCards(tester, find.byType(NoteCard));
    });

    testWidgets('the related notes', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await related.seedIndexed(container, [
        related.note(related.readId, 'Kettle care', related.readBody),
        related.note(
          related.relatedId,
          related.relatedTitle,
          related.relatedBody,
        ),
      ]);

      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/${related.readId}',
      );
      await related.revealRelatedNotes(tester);
      expectSharedCards(tester, related.regionCards());
    });

    testWidgets('the search results', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'The spare key is under the third flowerpot.',
      );

      await pumpApp(tester, database);
      await openSearch(tester);
      await type(tester, 'flowerpot');
      expectSharedCards(tester, resultCards());
    });
  });

  group('the delete on each screen lands on that screen’s note', () {
    testWidgets('the notes list', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'The spare key is under the third flowerpot.',
      );
      await seedNote(
        database,
        id: 'other',
        title: 'Other note',
        body: 'The boiler is serviced every autumn.',
      );

      await pumpApp(tester, database);
      await dragCardOnto(
        tester,
        find.widgetWithText(NoteCard, 'Probe note'),
        NoteCardAction.delete,
      );
      await tester.tap(find.text('Delete'));
      await tester.pump();
      await settleNoteRemoval(tester);

      final repository = repositoryFor(database);
      expect((await repository.getNote('probe')).isErr, isTrue);
      expect((await repository.getNote('other')).isOk, isTrue);
    });

    testWidgets('the related notes', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await related.seedIndexed(container, [
        related.note(related.readId, 'Kettle care', related.readBody),
        related.note(
          related.relatedId,
          related.relatedTitle,
          related.relatedBody,
        ),
      ]);

      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/${related.readId}',
      );
      await related.revealRelatedNotes(tester);

      await dragCardOnto(
        tester,
        related.cardTitled(related.relatedTitle),
        NoteCardAction.delete,
      );
      await tester.tap(find.text('Delete'));
      await tester.pump();
      await settleNoteRemoval(tester);

      final repository = repositoryFor(database);

      expect((await repository.getNote(related.relatedId)).isErr, isTrue);
      expect((await repository.getNote(related.readId)).isOk, isTrue);
    });

    testWidgets('the search results', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'The spare key is under the third flowerpot.',
      );
      await seedNote(
        database,
        id: 'other',
        title: 'Other note',
        body: 'The boiler is serviced every autumn.',
      );

      await pumpApp(tester, database);
      await openSearch(tester);
      await type(tester, 'flowerpot');

      await dragCardOnto(tester, resultCards(), NoteCardAction.delete);
      await tester.tap(find.text('Delete'));
      await tester.pump();
      await settleNoteRemoval(tester);

      final repository = repositoryFor(database);
      expect((await repository.getNote('probe')).isErr, isTrue);
      expect((await repository.getNote('other')).isOk, isTrue);
    });
  });
}
