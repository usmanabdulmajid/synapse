library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/failure.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/domain/note_sharing.dart';

import 'notes_card_actions_test.dart' show RecordingNoteSharer, dragCardOnto;
import 'notes_flow_test.dart' show cardTitled, repositoryFor, seedNote;
import 'support/test_harness.dart';

class _DeleteFailingRepository extends DriftNoteRepository {
  _DeleteFailingRepository(AppDatabase database)
    : super(
        database: database,
        embeddingProviderId: LocalHashEmbeddingProvider().providerId,
      );

  @override
  Future<Result<void>> deleteNote(String id) async =>
      const Err(StorageFailure('the test repository refused the delete'));
}

Future<void> seedTwoNotes(AppDatabase database) async {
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
    body: 'The boiler is serviced every October.',
  );
}

Future<void> askToDelete(WidgetTester tester, String title) async {
  await tester.longPress(cardTitled(title));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(find.byTooltip('Delete selected notes'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('cancelling the confirmation deletes nothing', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedTwoNotes(database);

    await pumpApp(tester, database);
    await askToDelete(tester, 'Probe note');
    expect(find.text('Delete this note?'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(TextButton, 'Cancel'),
      ),
    );
    await tester.pumpAndSettle();

    expect((await repositoryFor(database).getNote('probe')).isOk, isTrue);
    expect((await repositoryFor(database).getNote('other')).isOk, isTrue);
    expect(cardTitled('Probe note'), findsOneWidget);
    expect(cardTitled('Other note'), findsOneWidget);
  });

  testWidgets('confirming deletes exactly the note the card named', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedTwoNotes(database);

    await pumpApp(tester, database);
    await askToDelete(tester, 'Probe note');

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Delete'),
      ),
    );
    await tester.pumpAndSettle();

    expect((await repositoryFor(database).getNote('probe')).isErr, isTrue);
    expect((await repositoryFor(database).getNote('other')).isOk, isTrue);
    expect(cardTitled('Probe note'), findsNothing);
    expect(cardTitled('Other note'), findsOneWidget);
  });

  testWidgets('a refused delete keeps the note and says so', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedTwoNotes(database);

    await pumpApp(
      tester,
      database,
      repository: _DeleteFailingRepository(database),
    );
    await dragCardOnto(tester, cardTitled('Probe note'), NoteCardAction.delete);
    await tester.pump();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Delete'),
      ),
    );
    await tester.pumpAndSettle();

    expect(cardTitled('Probe note'), findsOneWidget);
    expect(
      find.text('Could not delete that note. Your note is still here.'),
      findsOneWidget,
    );
    expect((await repositoryFor(database).getNote('probe')).isOk, isTrue);
  });

  testWidgets('a share failure shows the port\'s sentence once', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedTwoNotes(database);
    final sharer = RecordingNoteSharer()
      ..answer = const NoteShareFailed('It did not leave Synapse.');

    await pumpApp(tester, database, noteSharer: sharer);
    await dragCardOnto(tester, cardTitled('Probe note'), NoteCardAction.share);
    await tester.pump();

    expect(sharer.calls, hasLength(1));
    expect(sharer.calls.single.title, 'Probe note');
    expect(
      sharer.calls.single.body,
      'The spare key is under the third flowerpot.',
    );
    expect(find.text('It did not leave Synapse.'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);

    expect((await repositoryFor(database).getNote('probe')).isOk, isTrue);
  });

  testWidgets('a dismissed share says nothing', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedTwoNotes(database);
    final sharer = RecordingNoteSharer()..answer = const NoteShareDismissed();

    await pumpApp(tester, database, noteSharer: sharer);
    await dragCardOnto(tester, cardTitled('Probe note'), NoteCardAction.share);
    await tester.pump();

    expect(sharer.calls, hasLength(1));

    expect(find.byType(SnackBar), findsNothing);
    expect(cardTitled('Probe note'), findsOneWidget);
    expect((await repositoryFor(database).getNote('probe')).isOk, isTrue);
  });
}
