library;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/presentation/ask/ask_screen.dart';
import 'package:synapse_app/presentation/notes/notes_screen.dart';

import 'notes_flow_test.dart' show seedNote;
import 'support/nav_bar.dart';
import 'support/test_harness.dart';

void main() {
  testWidgets('the answer survives leaving Ask and coming back', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(
      database,
      id: 'key',
      title: 'Spare key',
      body: 'The spare key is under the third flowerpot.',
    );

    await pumpApp(tester, database);
    await tapTab(tester, 'Ask');
    expect(find.text('Ask your notebook'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Where is the key?');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(
      find.text('Ask your notebook'),
      findsNothing,
      reason:
          'the question did not leave the empty state, so nothing was asked',
    );

    await tapTab(tester, 'Notes');
    await tester.pumpAndSettle();
    await tapTab(tester, 'Ask');
    await tester.pumpAndSettle();

    expect(find.byType(AskScreen), findsOneWidget);
    expect(
      find.text('Ask your notebook'),
      findsNothing,
      reason:
          'returning to Ask threw the answer away and showed the empty state',
    );
    expect(locationOf(tester), '/ask');
  });

  testWidgets('the search survives leaving the notes list and coming back', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(
      database,
      id: 'coffee',
      title: 'Coffee at home',
      body: 'The grinder setting matters more than the temperature.',
    );

    await pumpApp(tester, database);
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'grinder');
    await tester.pumpAndSettle();

    expect(find.byType(NotesScreen), findsOneWidget);
    expect(
      find.text('Coffee at home'),
      findsOneWidget,
      reason: 'the search did not run, so retention cannot be judged',
    );

    await tapTab(tester, 'Settings');
    await tester.pumpAndSettle();
    await tapTab(tester, 'Notes');
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField).first);
    expect(
      field.controller?.text,
      'grinder',
      reason: 'the query was lost when the destination was left',
    );
    expect(find.text('Coffee at home'), findsOneWidget);
    expect(locationOf(tester), '/notes');
  });

  testWidgets('a tab addressed by location opens that destination', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database);
    expect(locationOf(tester), '/notes');

    final router = AutoRouter.of(tester.element(find.byType(Scaffold).first));
    await router.navigatePath('/ask');
    await tester.pumpAndSettle();

    expect(locationOf(tester), '/ask');
    expect(find.byType(AskScreen), findsOneWidget);
    expect(find.text('Ask your notebook'), findsOneWidget);
  });
}
