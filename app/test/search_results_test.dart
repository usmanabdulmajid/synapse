library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

import 'notes_card_actions_test.dart' show dragCardOnto;
import 'notes_flow_test.dart' show repositoryFor, seedNote;
import 'notes_search_test.dart' show openSearch, resultCards, type;
import 'support/test_harness.dart';

Future<void> deleteFirstResult(WidgetTester tester) async {
  await tester.longPress(resultCards().first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(find.byTooltip('Delete selected notes'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(find.text('Delete'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  testWidgets('the peel deletes the result’s note, and the card goes at once', (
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

    expect(
      resultCards(),
      findsNothing,
      reason: 'the deleted result should not linger after the deletion',
    );

    expect((await repositoryFor(database).getNote('probe')).isErr, isTrue);
    await tester.pumpAndSettle();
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

    await deleteFirstResult(tester);

    expect(resultCards(), findsOneWidget);
    expect(
      tester.widget<NoteCard>(resultCards()).title,
      survivor,
      reason: 'the surviving result is the other note',
    );

    await type(tester, 'key');
    await tester.pumpAndSettle();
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
    await deleteFirstResult(tester);

    await type(tester, 'boiler');
    await tester.pumpAndSettle();
    expect(resultCards(), findsOneWidget);
    expect(tester.widget<NoteCard>(resultCards()).title, 'Another note');
  });
}
