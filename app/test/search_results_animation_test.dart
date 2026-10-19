library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

import 'notes_card_actions_test.dart' show dragCardOnto;
import 'notes_flow_test.dart' show repositoryFor, seedNote;
import 'notes_search_test.dart' show openSearch, resultCards, type;
import 'support/list_animation.dart';
import 'support/test_harness.dart';

void main() {
  testWidgets('the peel deletes the result’s note, and the card leaves', (
    tester,
  ) async {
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
      title: 'Another note',
      body: 'The boiler is serviced every autumn.',
    );

    await pumpApp(tester, database);
    await openSearch(tester);
    await type(tester, 'flowerpot');
    expect(resultCards(), findsOneWidget);

    await dragCardOnto(tester, resultCards(), NoteCardAction.delete);
    expect(find.text('Delete this note?'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pump();

    expect(resultCards(), findsOneWidget);
    expect(
      tester.widget<NoteCard>(resultCards()).title,
      'Probe note',
      reason: 'the departing card must be the result the reader deleted',
    );

    await settleNoteRemoval(tester);

    expect((await repositoryFor(database).getNote('probe')).isErr, isTrue);
    expect(resultCards(), findsNothing);
    expect(find.text('No matches'), findsOneWidget);
  });

  testWidgets('the deleted note does not come back after the re-run', (
    tester,
  ) async {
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
      title: 'Another note',
      body: 'The shed key is in the tin.',
    );

    await pumpApp(tester, database);
    await openSearch(tester);
    await type(tester, 'key');
    expect(resultCards(), findsNWidgets(2));
    final ranked = [
      for (final card in tester.widgetList<NoteCard>(resultCards())) card.title,
    ];
    final survivor = ranked.last;

    await tester.longPress(resultCards().first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Delete'));
    await tester.pump();

    await settleNoteRemoval(tester);
    expect(resultCards(), findsOneWidget);
    expect(
      tester.widget<NoteCard>(resultCards()).title,
      survivor,
      reason: 'the surviving result is the other note',
    );

    await type(tester, 'key');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await settleNoteRemoval(tester);
    expect(resultCards(), findsOneWidget);
    expect(tester.widget<NoteCard>(resultCards()).title, survivor);
  });

  testWidgets('typing after a deletion still searches', (tester) async {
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
      title: 'Another note',
      body: 'The boiler is serviced every autumn.',
    );

    await pumpApp(tester, database);
    await openSearch(tester);
    await type(tester, 'flowerpot');
    await tester.longPress(resultCards());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Delete'));
    await tester.pump();
    await settleNoteRemoval(tester);

    await type(tester, 'boiler');
    await tester.pump(const Duration(milliseconds: 50));
    expect(resultCards(), findsOneWidget);
    expect(tester.widget<NoteCard>(resultCards()).title, 'Another note');
  });
}
