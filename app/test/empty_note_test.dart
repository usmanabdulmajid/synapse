library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/presentation/notes/notes_screen.dart';

import 'package:synapse_app/domain/attachment_picker.dart';

import 'note_editor_layout_test.dart' show usePhoneScreen;
import 'support/note_body.dart';
import 'support/image_bytes.dart';
import 'support/test_harness.dart';

Future<int> storedNotes(AppDatabase database) async {
  final result = await repositoryOf(createTestContainer(database)).listNotes();
  return result.valueOrNull?.length ?? -1;
}

Future<void> openNewNote(WidgetTester tester, AppDatabase database) async {
  usePhoneScreen(tester);
  await pumpApp(tester, database, initialLocation: '/notes/new', settle: false);
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}

Future<void> leave(WidgetTester tester, AppDatabase database) async {
  await tester.tap(find.byTooltip('Close note'));
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}

Future<void> leaveBySystemBack(WidgetTester tester) async {
  final handled = await tester.binding.handlePopRoute();
  expect(handled, isTrue);
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}

void main() {
  testWidgets('an untouched new note is gone when the editor closes', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await openNewNote(tester, database);
    expect(
      await storedNotes(database),
      1,
      reason: 'created eagerly for its id',
    );

    await leave(tester, database);

    expect(
      await storedNotes(database),
      0,
      reason: 'nothing was added, so nothing is left behind',
    );

    await tester.pump();
    expect(find.byType(NotesScreen), findsOneWidget);
  });

  testWidgets('and so is one left by the system back gesture', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await openNewNote(tester, database);
    expect(await storedNotes(database), 1);

    await leaveBySystemBack(tester);

    expect(await storedNotes(database), 0);
  });

  testWidgets('a new note with words in it is saved', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await openNewNote(tester, database);
    await typeBody(tester, 'The spare key');
    await tester.pump();

    await leave(tester, database);

    final stored = await repositoryOf(createTestContainer(database))
        .listNotes();
    expect(stored.valueOrNull, hasLength(1));
    expect(stored.valueOrNull!.single.body, contains('The spare key'));
  });

  testWidgets('a new note typed into and then erased is not saved', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await openNewNote(tester, database);
    await typeBody(tester, 'Something');
    await tester.pump();
    await typeBody(tester, '');
    await tester.pump();

    await leave(tester, database);

    expect(
      await storedNotes(database),
      0,
      reason: 'nothing was left in it, so nothing is left behind',
    );
  });

  testWidgets('a new note with an image is kept, even with no words', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await openNewNote(tester, database);

    final note = (await repositoryOf(
      createTestContainer(database),
    ).listNotes()).valueOrNull!.single;
    await repositoryOf(createTestContainer(database))
        .attachImage(noteId: note.id, picked: PickedImage(tinyPng()));

    await leave(tester, database);

    expect(await storedNotes(database), 1);
  });

  testWidgets('a note that existed and was emptied is saved as it was left', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final repository = repositoryOf(createTestContainer(database));
    await repository.saveNote(
      Note(
        id: 'written',
        title: 'House',
        body: 'The spare key is under the third flowerpot.',
        updatedAt: DateTime(2026, 10, 1),
        createdAt: DateTime(2026, 10, 1),
      ),
    );

    usePhoneScreen(tester);
    await pumpApp(tester, database, initialLocation: '/notes/written');
    await typeBody(tester, '');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await leave(tester, database);

    final stored = await repository.listNotes();
    expect(stored.valueOrNull, hasLength(1));
    expect(stored.valueOrNull!.single.body, isEmpty);
  });
}
