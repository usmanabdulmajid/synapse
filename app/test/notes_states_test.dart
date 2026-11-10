library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/failure.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/repositories.dart';

import 'support/test_harness.dart';

const StorageFailure _saveRefusal = StorageFailure(
  'the note could not be written',
);

class AlwaysFailingRepository implements NoteRepository {
  AlwaysFailingRepository({this.reads, this.failSaves = true});

  final NoteRepository? reads;

  bool failSaves;

  int saveAttempts = 0;

  @override
  Future<Result<List<Note>>> listNotes() async =>
      reads?.listNotes() ??
      const Err(StorageFailure('the notes table could not be read'));

  @override
  Future<Result<Note>> getNote(String id) async =>
      reads?.getNote(id) ??
      const Err(StorageFailure('the note could not be read'));

  @override
  Future<Result<Note>> saveNote(Note note) async {
    saveAttempts++;
    if (failSaves) return const Err(_saveRefusal);
    return reads?.saveNote(note) ?? const Err(_saveRefusal);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('the notes list', () {
    testWidgets('loading is shown while the notes are read', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(tester, database, settle: false);
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
    });

    testWidgets('empty is shown when there are no notes', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(tester, database);

      expect(find.text('No notes yet'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('a storage failure is shown, not a spinner forever', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(tester, database, repository: AlwaysFailingRepository());

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(
        find.text('Could not read your notes. Restart the app.'),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('No notes yet'), findsNothing);
    });
  });

  group('the note editor', () {
    testWidgets('loading is shown while the note is read', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/probe',
        settle: false,
      );

      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
    });

    testWidgets('a note that is not there says so rather than breaking', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(tester, database, initialLocation: '/notes/never-existed');

      expect(find.text('Note not found'), findsOneWidget);
      expect(find.text('Note title'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('a storage failure is shown, not a blank form', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/probe',
        repository: AlwaysFailingRepository(),
      );

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(
        find.text('Could not read your notes. Restart the app.'),
        findsOneWidget,
      );
      expect(find.text('Note not found'), findsNothing);

      expect(find.byType(TextField), findsNothing);
    });
  });
}
