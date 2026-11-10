library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:auto_route/auto_route.dart';
import 'package:synapse_app/app/back.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/secret_store.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/injection.dart';
import 'package:synapse_app/main.dart';
import 'package:synapse_app/presentation/ask/ask_screen.dart';
import 'package:synapse_app/presentation/ask/other_retrieved_notes_screen.dart';
import 'package:synapse_app/presentation/editor/note_editor_screen.dart';
import 'package:synapse_app/presentation/notebook/related_notes_screen.dart';
import 'package:synapse_app/presentation/settings/settings_rows.dart';
import 'package:synapse_app/presentation/shell/home_screen.dart';

import 'ask_screen_test.dart' show FixedReplyLlm;
import 'notes_flow_test.dart' show seedNote;
import 'notes_search_test.dart' show openSearch, resultCards, searchField, type;
import 'related_notes_screen_test.dart'
    show
        readBody,
        readId,
        readTitle,
        relatedBody,
        relatedId,
        relatedTitle,
        seedIndexed;
import 'support/nav_bar.dart' show navAddButton;
import 'support/test_harness.dart';

String locationOf(WidgetTester tester) {
  final anchor = find.byType(NoteEditorScreen).evaluate().isNotEmpty
      ? find.byType(NoteEditorScreen)
      : find.byType(AskScreen).evaluate().isNotEmpty
      ? find.byType(AskScreen)
      : find.byType(HomeScreen).evaluate().isNotEmpty
      ? find.byType(HomeScreen)
      : find.byType(Scaffold).first;
  return AutoRouter.of(tester.element(anchor)).currentUrl;
}

Note note(String id, String title, String body, DateTime saved) =>
    Note(id: id, title: title, body: body, updatedAt: saved, createdAt: saved);

Future<void> openAsk(
  WidgetTester tester,
  AppDatabase database,
  List<Note> notes, {
  String reply = 'The key is under the flowerpot [1].',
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

  await tester.enterText(find.byType(TextField).first, 'Where is the key?');
  await tester.testTextInput.receiveAction(TextInputAction.send);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

List<Note> twoNotes() => [
  note(
    'house',
    'House access details',
    'Front door code is 4417. The spare key is under the flowerpot.',
    DateTime(2026, 10, 12),
  ),
  note(
    'bike',
    'Bike notes',
    'The shed key is in the tin. The bike chain needs oil.',
    DateTime(2026, 10, 3),
  ),
];

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> openCitedNote(WidgetTester tester) async {
  await tester.tap(find.byType(AnswerSourceCard).first);
  await settle(tester);
}

Future<void> closeNote(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Close note'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 650));
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> pressBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await settle(tester);
}

void main() {
  testWidgets('closing a note opened from Ask returns to Ask', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await openAsk(tester, database, [twoNotes().first]);

    expect(find.byType(AnswerPanel), findsOneWidget);
    await openCitedNote(tester);

    expect(find.byType(NoteEditorScreen), findsOneWidget);
    expect(locationOf(tester), startsWith('/notes/house'));

    await closeNote(tester);

    expect(find.byType(NoteEditorScreen), findsNothing);
    expect(find.byType(AskScreen), findsOneWidget);
    expect(locationOf(tester), '/ask');

    expect(
      find.textContaining('The key is under the flowerpot'),
      findsOneWidget,
    );
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller?.text,
      'Where is the key?',
    );
  });

  testWidgets('system back from a note opened on Ask returns to Ask', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await openAsk(tester, database, [twoNotes().first]);

    await openCitedNote(tester);
    expect(find.byType(NoteEditorScreen), findsOneWidget);

    await pressBack(tester);

    expect(find.byType(NoteEditorScreen), findsNothing);
    expect(find.byType(AskScreen), findsOneWidget);
    expect(locationOf(tester), '/ask');
    expect(
      find.textContaining('The key is under the flowerpot'),
      findsOneWidget,
    );
  });

  testWidgets('two back answers from a cold note rebuild one stack, not two', (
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

    await pumpApp(tester, database, initialLocation: '/notes/probe');
    expect(find.byType(NoteEditorScreen), findsOneWidget);

    final router = AutoRouter.of(tester.element(find.byType(NoteEditorScreen)))
        .root;
    expect(handleBack(router), isTrue);
    expect(handleBack(router), isTrue, reason: 'the second answer is consumed');

    await settle(tester);

    expect(find.byType(NoteEditorScreen), findsNothing);
    expect(locationOf(tester), '/notes');

    expect(router.stackData.map((page) => page.path), ['/']);
  });

  testWidgets(
    'two back answers from a cold related-notes link keep one note below',
    (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      final saved = DateTime(2026, 10, 3);
      await seedIndexed(container, [
        note(readId, readTitle, readBody, saved),
        note(relatedId, relatedTitle, relatedBody, saved),
      ]);

      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/$readId/related',
      );
      expect(find.byType(RelatedNotesScreen), findsOneWidget);

      final router = AutoRouter.of(
        tester.element(find.byType(RelatedNotesScreen)),
      ).root;
      expect(handleBack(router), isTrue);
      expect(
        handleBack(router),
        isTrue,
        reason: 'the second answer is consumed',
      );

      await settle(tester);

      expect(find.byType(RelatedNotesScreen), findsNothing);
      expect(locationOf(tester), '/notes/$readId');
      expect(router.stackData.map((page) => page.path), ['/notes/:id']);
    },
  );

  testWidgets('two back answers from Ask switch tabs once, not twice', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await pumpApp(tester, database, initialLocation: '/ask');

    final router = AutoRouter.of(tester.element(find.byType(AskScreen))).root;
    expect(handleBack(router), isTrue);
    expect(handleBack(router), isTrue, reason: 'the second answer is consumed');

    await settle(tester);

    expect(find.byType(AskScreen), findsNothing);
    expect(locationOf(tester), '/notes');

    expect(router.stackData.map((page) => page.path), ['/']);
  });

  testWidgets(
    'Ask → Other Retrieved Notes → note closes back onto both, in order',
    (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await openAsk(tester, database, twoNotes());

      expect(find.text('View 1 other retrieved note'), findsOneWidget);
      await tester.tap(find.text('View 1 other retrieved note'));
      await settle(tester);
      expect(find.byType(OtherRetrievedNotesScreen), findsOneWidget);

      await openCitedNote(tester);
      expect(find.byType(NoteEditorScreen), findsOneWidget);
      expect(locationOf(tester), startsWith('/notes/bike'));

      await closeNote(tester);

      expect(find.byType(OtherRetrievedNotesScreen), findsOneWidget);
      expect(find.byType(AskScreen), findsNothing);
      expect(find.textContaining('shed key'), findsOneWidget);

      await pressBack(tester);

      expect(find.byType(OtherRetrievedNotesScreen), findsNothing);
      expect(find.byType(AskScreen), findsOneWidget);
      expect(locationOf(tester), '/ask');
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller?.text,
        'Where is the key?',
      );
    },
  );

  testWidgets('a note opened from the list keeps the list underneath', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await repositoryOf(createTestContainer(database)).saveNote(
      note(
        'probe',
        'Probe note',
        'The spare key is under the third flowerpot.',
        DateTime(2026, 10, 3),
      ),
    );

    await pumpApp(tester, database);
    await tester.tap(find.widgetWithText(NoteCard, 'Probe note'));
    await settle(tester);
    expect(locationOf(tester), '/notes/probe');

    final editor = AutoRouter.of(tester.element(find.byType(NoteEditorScreen)));
    expect(
      editor.canPop(),
      isTrue,
      reason: 'the notes list must be the page underneath the note',
    );

    await closeNote(tester);

    expect(find.byType(NoteEditorScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(locationOf(tester), '/notes');
    expect(find.widgetWithText(NoteCard, 'Probe note'), findsOneWidget);
  });

  testWidgets(
    'a note opened from a search result keeps the search underneath',
    (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'The spare key is under the third flowerpot.',
      );

      await pumpApp(tester, database);
      await openSearch(tester);
      await type(tester, 'flowerpot');
      expect(resultCards(), findsOneWidget);

      await tester.tap(resultCards().first);
      await settle(tester);
      expect(find.byType(NoteEditorScreen), findsOneWidget);

      expect(locationOf(tester), startsWith('/notes/probe?start='));

      await closeNote(tester);

      expect(find.byType(NoteEditorScreen), findsNothing);
      expect(searchField(), findsOneWidget);
      expect(
        tester.widget<TextField>(searchField()).controller?.text,
        'flowerpot',
      );
      expect(resultCards(), findsOneWidget);
      expect(locationOf(tester), '/notes');
    },
  );

  testWidgets('a Settings page opened from Ask closes back onto Ask', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await pumpApp(tester, database, initialLocation: '/ask');

    await tester.tap(find.text('Add API key'));
    await settle(tester);
    expect(locationOf(tester), '/settings/answer');

    await tester.tap(find.byTooltip('Back'));
    await settle(tester);

    expect(find.byType(AskScreen), findsOneWidget);
    expect(locationOf(tester), '/ask');
  });

  testWidgets(
    'Related notes → note closes back onto Related notes, then the editor',
    (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      final saved = DateTime(2026, 10, 3);
      await seedIndexed(container, [
        note(readId, readTitle, readBody, saved),
        note(relatedId, relatedTitle, relatedBody, saved),
      ]);

      await pumpApp(tester, database, initialLocation: '/notes/$readId');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(seeRelatedNotesButton));
      await settle(tester);
      expect(find.byType(RelatedNotesScreen), findsOneWidget);

      await tester.tap(find.widgetWithText(NoteCard, relatedTitle));
      await settle(tester);
      expect(find.byType(NoteEditorScreen), findsOneWidget);
      expect(locationOf(tester), '/notes/$relatedId');

      await closeNote(tester);

      expect(find.byType(RelatedNotesScreen), findsOneWidget);
      expect(find.widgetWithText(NoteCard, relatedTitle), findsOneWidget);

      await pressBack(tester);

      expect(find.byType(RelatedNotesScreen), findsNothing);
      expect(find.byType(NoteEditorScreen), findsOneWidget);
      expect(locationOf(tester), '/notes/$readId');
      expect(find.widgetWithText(TextField, readTitle), findsOneWidget);
    },
  );

  testWidgets('returning to Related notes keeps its scroll position', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final container = createTestContainer(database);
    final saved = DateTime(2026, 10, 3);

    await seedIndexed(container, [
      note(readId, readTitle, readBody, saved),
      note(relatedId, relatedTitle, relatedBody, saved),
      note('related-2', 'Kettle notes 2', relatedBody, saved),
      note('related-3', 'Kettle notes 3', relatedBody, saved),
    ]);

    await pumpApp(tester, database, initialLocation: '/notes/$readId');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(seeRelatedNotesButton));
    await settle(tester);
    expect(find.byType(RelatedNotesScreen), findsOneWidget);

    final list = find
        .descendant(
          of: find.byType(RelatedNotesScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.drag(list, const Offset(0, -120));
    await tester.pumpAndSettle();
    final offset = tester.state<ScrollableState>(list).position.pixels;
    expect(offset, greaterThan(0), reason: 'the list did not scroll');

    await tester.tap(find.widgetWithText(NoteCard, 'Kettle notes 3'));
    await settle(tester);
    expect(find.byType(NoteEditorScreen), findsOneWidget);

    await closeNote(tester);

    expect(find.byType(RelatedNotesScreen), findsOneWidget);
    expect(find.byType(NoteEditorScreen), findsNothing);
    expect(
      tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(RelatedNotesScreen),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position
          .pixels,
      offset,
    );
  });

  testWidgets('a Settings page opened from the overview keeps it underneath', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await pumpApp(tester, database, initialLocation: '/settings');

    await tester.tap(find.widgetWithText(SettingsRow, 'Answer generation'));
    await settle(tester);
    expect(locationOf(tester), '/settings/answer');

    final page = AutoRouter.of(
      tester.element(find.widgetWithText(AppBar, 'Answer generation')),
    );
    expect(
      page.canPop(),
      isTrue,
      reason: 'the Settings overview must be the page underneath',
    );

    await tester.tap(find.byTooltip('Back'));
    await settle(tester);

    expect(locationOf(tester), '/settings');
    expect(find.text('Configure your notebook.'), findsOneWidget);
  });

  testWidgets('a new note opened from Ask closes back onto Ask', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await pumpApp(tester, database, initialLocation: '/ask');

    await tester.tap(navAddButton());
    await settle(tester);
    expect(find.byType(NoteEditorScreen), findsOneWidget);
    expect(locationOf(tester), startsWith('/notes/'));

    final editor = AutoRouter.of(tester.element(find.byType(NoteEditorScreen)));
    expect(
      editor.canPop(),
      isTrue,
      reason: 'the Ask screen must be the page underneath the new note',
    );

    await closeNote(tester);

    expect(find.byType(AskScreen), findsOneWidget);
    expect(locationOf(tester), '/ask');
  });

  testWidgets('a cold related-notes link goes back to its note', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final container = createTestContainer(database);
    final saved = DateTime(2026, 10, 3);
    await seedIndexed(container, [
      note(readId, readTitle, readBody, saved),
      note(relatedId, relatedTitle, relatedBody, saved),
    ]);

    await pumpApp(tester, database, initialLocation: '/notes/$readId/related');
    await tester.pumpAndSettle();
    expect(find.byType(RelatedNotesScreen), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await settle(tester);

    expect(find.byType(NoteEditorScreen), findsOneWidget);
    expect(locationOf(tester), '/notes/$readId');
  });

  testWidgets('repeated navigation never grows or loses the stack', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await openAsk(tester, database, twoNotes());

    for (var round = 0; round < 2; round++) {
      await openCitedNote(tester);
      expect(find.byType(NoteEditorScreen), findsOneWidget);
      await closeNote(tester);
      expect(find.byType(AskScreen), findsOneWidget);
      expect(locationOf(tester), '/ask');
    }

    await tester.tap(find.text('View 1 other retrieved note'));
    await settle(tester);
    await openCitedNote(tester);
    await closeNote(tester);
    expect(find.byType(OtherRetrievedNotesScreen), findsOneWidget);
    await pressBack(tester);
    expect(find.byType(AskScreen), findsOneWidget);
    expect(locationOf(tester), '/ask');

    await openCitedNote(tester);
    await pressBack(tester);
    expect(find.byType(AskScreen), findsOneWidget);
    expect(
      find.textContaining('The key is under the flowerpot'),
      findsOneWidget,
    );
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller?.text,
      'Where is the key?',
    );
  });
}
