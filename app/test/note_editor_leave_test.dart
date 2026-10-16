library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/presentation/editor/note_editor_screen.dart';

import 'notes_flow_test.dart'
    show
        editorBodyField,
        locationOf,
        repositoryFor,
        seedNote,
        settleSave,
        startNewNote;
import 'support/test_harness.dart';

const String _typed = 'TYPED AND THEN LEFT AT ONCE.';

Future<void> _settleTheLeave(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await settleSave(tester);
}

Future<String> _storedBody(AppDatabase database, String id) async =>
    (await repositoryFor(database).getNote(id)).valueOrNull!.body;

Future<void> _openFromTheList(WidgetTester tester, String title) async {
  await tester.tap(
    find.ancestor(of: find.text(title), matching: find.byType(ListTile)),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  testWidgets('a back press inside the debounce window still saves', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(
      database,
      id: 'probe',
      title: 'Probe note',
      body: 'The original body.',
    );

    await pumpApp(tester, database);
    await _openFromTheList(tester, 'Probe note');
    expect(find.byType(NoteEditorScreen), findsOneWidget);

    await tester.enterText(editorBodyField(), _typed);

    await tester.pump(const Duration(milliseconds: 100));

    await tester.binding.handlePopRoute();
    await _settleTheLeave(tester);

    expect(
      await _storedBody(database, 'probe'),
      contains(_typed),
      reason: 'a back press must not cancel the pending save',
    );
  });

  testWidgets('a created note left by a back press saves too', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database);
    await startNewNote(tester);
    final id = locationOf(tester).substring('/notes/'.length);

    await tester.enterText(editorBodyField(), _typed);
    await tester.pump(const Duration(milliseconds: 100));

    await tester.binding.handlePopRoute();
    await _settleTheLeave(tester);

    expect(
      await _storedBody(database, id),
      contains(_typed),
      reason: 'leaving a note that was just created must not lose the text',
    );
  });

  testWidgets('the check control still saves, and still leaves', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(
      database,
      id: 'probe',
      title: 'Probe note',
      body: 'The original body.',
    );

    await pumpApp(tester, database);
    await _openFromTheList(tester, 'Probe note');

    await tester.enterText(editorBodyField(), _typed);
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byTooltip('Save and close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));

    expect(await _storedBody(database, 'probe'), contains(_typed));
    expect(locationOf(tester), '/notes');
  });
}
