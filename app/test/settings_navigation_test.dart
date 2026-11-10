library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/presentation/settings/settings_rows.dart';

import 'support/nav_bar.dart';
import 'support/test_harness.dart';

const List<(String, String, String)> destinations = [
  ('Answer generation', '/settings/answer', 'API key'),
  ('Search & indexing', '/settings/indexing', 'Index now'),
  ('Notebook & data', '/settings/data', 'Export notebook'),
  ('Privacy & storage', '/settings/privacy', 'Where your notes live'),
  ('How Synapse works', '/settings/how-it-works', 'Two ways to answer'),
  ('Advanced / Demo', '/settings/advanced', 'Load sample notes'),
];

void main() {
  testWidgets('every settings destination opens, and back returns', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await repositoryOf(createTestContainer(database)).saveNote(
      Note(
        id: 'probe',
        title: 'Probe note',
        body: 'The spare key is under the third flowerpot.',
        updatedAt: DateTime(2026, 10, 3),
        createdAt: DateTime(2026, 10, 3),
      ),
    );

    await pumpApp(tester, database, initialLocation: '/settings');
    expect(find.text('Configure your notebook.'), findsOneWidget);

    for (final (title, location, proof) in destinations) {
      final row = find.widgetWithText(SettingsRow, title);
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(locationOf(tester), location, reason: title);
      expect(find.text(proof), findsOneWidget, reason: '$title did not open');

      expect(find.text('Configure your notebook.'), findsNothing);

      await tester.tap(find.byTooltip('Back'));
      await tester.pump();

      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();

      expect(locationOf(tester), '/settings', reason: 'back from $title');

      expect(
        find.widgetWithText(SettingsRow, title),
        findsOneWidget,
        reason: 'back from $title did not return to the directory',
      );
    }

    final notes = await repositoryOf(createTestContainer(database)).listNotes();
    expect(notes.valueOrNull?.map((note) => note.id), ['probe']);
  });

  testWidgets('the directory holds no form, action or destructive control', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database, initialLocation: '/settings');

    expect(find.byType(TextField), findsNothing);
    expect(find.text('Save key'), findsNothing);
    expect(find.text('Index now'), findsNothing);
    expect(find.text('Load sample notes'), findsNothing);
    expect(find.text('Clear all notes'), findsNothing);
    expect(find.byType(FilledButton), findsNothing);

    final scrollable = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    final seen = <String>{};
    for (final (title, _, _) in destinations) {
      final row = find.widgetWithText(SettingsRow, title);
      if (row.evaluate().isEmpty) {
        await tester.scrollUntilVisible(row, 200, scrollable: scrollable);
      }
      expect(row, findsOneWidget, reason: title);
      seen.add(title);
    }
    expect(seen.length, destinations.length, reason: 'a row is missing');
  });
}
