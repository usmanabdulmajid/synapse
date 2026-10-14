import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/nav_bar.dart';
import 'support/test_harness.dart';

void main() {
  testWidgets('boots into an empty notebook', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database);

    expect(find.text('Synapse'), findsOneWidget);
    expect(find.text('No notes yet'), findsOneWidget);

    expect(navAddButton(), findsOneWidget);
  });

  testWidgets('all three destinations are reachable', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database);

    expect(find.text('Ask'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    await tester.tap(find.text('Ask'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Ask your notebook'), findsOneWidget);
    expect(find.text('Ask your notes a question…'), findsOneWidget);
  });

  testWidgets('demo mode is disclosed on the ask screen', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database);
    await tester.tap(find.text('Ask'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(
      find.textContaining('Demo mode: answers are extracted'),
      findsOneWidget,
    );
  });

  testWidgets('the settings screen explains where the key lives', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database);
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('API key'), findsOneWidget);
    expect(find.text('Save key'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.textContaining('no secure storage'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('no secure storage'), findsOneWidget);
  });

  testWidgets('the settings screen exposes the indexing controls', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database);
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Load sample notebook'), findsOneWidget);
    expect(find.text('Index now'), findsOneWidget);
  });
}
