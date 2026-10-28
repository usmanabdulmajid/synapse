library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/secret_store.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/injection.dart';
import 'package:synapse_app/main.dart';
import 'package:synapse_app/presentation/ask/ask_screen.dart';
import 'package:synapse_app/presentation/editor/note_editor_screen.dart';
import 'package:synapse_app/presentation/ask/other_retrieved_notes_screen.dart';

import 'ask_screen_test.dart' show FixedReplyLlm;
import 'support/test_harness.dart';

Future<void> _ask(
  WidgetTester tester,
  AppDatabase database,
  List<Note> notes, {
  String reply = 'The key is under the flowerpot [1].',
  String question = 'Where is the key?',
}) async {
  final repository = repositoryOf(createTestContainer(database));
  for (final note in notes) {
    await repository.saveNote(note);
  }

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        secretStoreProvider.overrideWithValue(InMemorySecretStore()),
        isPublicDemoProvider.overrideWithValue(false),
        activeLlmProvider.overrideWith((ref) async => FixedReplyLlm(reply)),
      ],
      child: const SynapseApp(initialLocation: '/ask'),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));

  await tester.enterText(find.byType(TextField).first, question);
  await tester.testTextInput.receiveAction(TextInputAction.send);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

Note _note(String id, String title, String body, DateTime saved) =>
    Note(id: id, title: title, body: body, updatedAt: saved, createdAt: saved);

void main() {
  testWidgets(
    'the cited source is primary and the rest open on their own page',
    (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await _ask(tester, database, [
        _note(
          'house',
          'House access details',
          'Front door code is 4417. The spare key is under the flowerpot.',
          DateTime(2026, 10, 12),
        ),
        _note(
          'bike',
          'Bike notes',
          'The shed key is in the tin. The bike chain needs oil.',
          DateTime(2026, 10, 3),
        ),
      ]);

      expect(find.text('1 cited note'), findsOneWidget);
      final card = tester.widget<AnswerSourceCard>(
        find.byType(AnswerSourceCard),
      );
      final citedTitle = card.source.title;
      expect(find.text('Cited note · Saved October 12'), findsOneWidget);
      final action = find.text('View 1 other retrieved note');
      expect(action, findsOneWidget);

      expect(
        tester.getRect(action).bottom,
        lessThan(tester.getRect(find.byType(GlassNavBar)).top),
      );

      await tester.tap(action);
      await tester.pumpAndSettle();

      expect(find.byType(OtherRetrievedNotesScreen), findsOneWidget);
      expect(find.text('Other Retrieved Notes'), findsOneWidget);
      expect(find.byType(AnswerSourceCard), findsOneWidget);
      expect(find.textContaining('Cited note'), findsNothing);
      expect(find.text('Retrieved note · Saved October 3'), findsOneWidget);
      expect(
        find.widgetWithText(AnswerSourceCard, citedTitle),
        findsNothing,
        reason: 'the cited note was listed among the uncited candidates',
      );
      expect(find.textContaining('shed key'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(OtherRetrievedNotesScreen), findsNothing);
      expect(find.byType(AskScreen), findsOneWidget);
      expect(
        find.textContaining('The key is under the flowerpot'),
        findsOneWidget,
      );
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller?.text,
        'Where is the key?',
      );
    },
  );

  testWidgets('an uncited card still opens its originating note', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await _ask(tester, database, [
      _note(
        'house',
        'House access details',
        'Front door code is 4417. The spare key is under the flowerpot.',
        DateTime(2026, 10, 12),
      ),
      _note(
        'bike',
        'Bike notes',
        'The shed key is in the tin. The bike chain needs oil.',
        DateTime(2026, 10, 3),
      ),
    ]);

    await tester.tap(find.text('View 1 other retrieved note'));
    await tester.pumpAndSettle();
    expect(find.byType(AnswerSourceCard), findsOneWidget);

    await tester.tap(find.byType(AnswerSourceCard));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(NoteEditorScreen), findsOneWidget);
    final router = GoRouter.of(tester.element(find.byType(NoteEditorScreen)));
    final matches = router.routerDelegate.currentConfiguration.matches;

    expect(
      router.routerDelegate.currentConfiguration.last.matchedLocation,
      startsWith('/notes/'),
    );
    expect(
      matches[matches.length - 2].matchedLocation,
      '/ask/other',
      reason: 'the retrieved-notes page must stay underneath the note',
    );
    expect(
      router.routeInformationProvider.value.uri.toString(),
      startsWith('/notes/'),
      reason: 'the address still names the note that was opened',
    );
  });

  testWidgets('no action when every passage was cited', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await _ask(tester, database, [
      _note(
        'house',
        'House access details',
        'The spare key is under the flowerpot.',
        DateTime(2026, 10, 12),
      ),
    ]);

    expect(find.textContaining('other retrieved'), findsNothing);

    GoRouter.of(tester.element(find.byType(AskScreen))).push('/ask/other');
    await tester.pumpAndSettle();

    expect(find.text('Other Retrieved Notes'), findsOneWidget);
    expect(find.text('No other retrieved notes'), findsOneWidget);
    expect(
      find.textContaining(
        'All the retrieved passages used for this answer are already shown',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a cold address shows a deliberate empty state', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          secretStoreProvider.overrideWithValue(InMemorySecretStore()),
          isPublicDemoProvider.overrideWithValue(false),
        ],
        child: const SynapseApp(initialLocation: '/ask/other'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(OtherRetrievedNotesScreen), findsOneWidget);
    expect(find.text('Other Retrieved Notes'), findsOneWidget);
    expect(find.text('No other retrieved notes'), findsOneWidget);
    expect(
      find.text('Ask a question to see the passages behind its answer.'),
      findsOneWidget,
    );
  });
}
