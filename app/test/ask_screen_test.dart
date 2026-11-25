library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/failure.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/data/secret_store.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/repositories.dart';
import 'package:synapse_app/injection.dart';
import 'package:synapse_app/main.dart';
import 'package:synapse_app/presentation/ask/ask_screen.dart';
import 'package:synapse_app/presentation/settings/answer_generation_screen.dart';
import 'package:synapse_core/synapse_core.dart';

import 'support/test_harness.dart';

class FixedReplyLlm implements LlmProvider {
  FixedReplyLlm(this.reply);

  final String reply;

  @override
  String get providerId => 'fixed';

  @override
  Future<bool> isConfigured() async => true;

  @override
  Stream<Result<String>> streamCompletion(String prompt) async* {
    yield Ok(reply);
  }
}

class PendingLlm implements LlmProvider {
  final _controller = StreamController<Result<String>>();

  @override
  String get providerId => 'pending';

  @override
  Future<bool> isConfigured() async => true;

  @override
  Stream<Result<String>> streamCompletion(String prompt) => _controller.stream;

  Future<void> finish() => _controller.close();
}

class FailingLlm implements LlmProvider {
  const FailingLlm(this.failure);

  final Failure failure;

  @override
  String get providerId => 'failing';

  @override
  Future<bool> isConfigured() async => true;

  @override
  Stream<Result<String>> streamCompletion(String prompt) async* {
    yield Err(failure);
  }
}

Future<void> pumpAskApp(
  WidgetTester tester, {
  required AppDatabase database,
  required LlmProvider llm,
}) async {
  final repository = repositoryOf(createTestContainer(database));
  await repository.saveNote(
    Note(
      id: 'house',
      title: 'House',
      body: 'The spare key is under the third flowerpot.',
      updatedAt: DateTime(2026, 10, 3),
      createdAt: DateTime(2026, 10, 3),
      paper: 'pink',
    ),
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),

        secretStoreProvider.overrideWithValue(InMemorySecretStore()),
        activeLlmProvider.overrideWith((ref) async => llm),
      ],
      child: const SynapseApp(initialLocation: '/ask'),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> pumpAskScreen(
  WidgetTester tester, {
  required AppDatabase database,
  required LlmProvider llm,
}) async {
  await pumpAskApp(tester, database: database, llm: llm);
  await tester.enterText(
    find.byType(TextField).first,
    'Where is the spare key?',
  );
  await tester.testTextInput.receiveAction(TextInputAction.send);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  testWidgets('the composer disables send until a real question is typed', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await pumpAskApp(
      tester,
      database: database,
      llm: FixedReplyLlm('Under the flowerpot [1].'),
    );

    IconButton send() => tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, LucideIcons.send),
    );
    expect(send().onPressed, isNull, reason: 'empty input must not submit');

    await tester.enterText(find.byType(TextField).first, '   ');
    await tester.pump();
    expect(send().onPressed, isNull, reason: 'whitespace must not submit');

    await tester.enterText(find.byType(TextField).first, 'Where is the key?');
    await tester.pump();
    expect(send().onPressed, isNotNull);

    await tester.tap(find.widgetWithIcon(IconButton, LucideIcons.send));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Answer'), findsOneWidget);
  });

  for (final width in [320.0, 600.0]) {
    testWidgets('the notice fits at ${width.toInt()}px', (tester) async {
      tester.view.physicalSize = Size(width, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final database = createTestDatabase();
      addTearDown(database.close);
      await pumpAskApp(
        tester,
        database: database,
        llm: const ExtractiveLlmProvider(),
      );

      expect(find.text('Extracted from your notes'), findsOneWidget);
      expect(find.text('Add API key'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('with no key, the screen says the answer is extracted', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await pumpAskApp(
      tester,
      database: database,
      llm: const ExtractiveLlmProvider(),
    );

    expect(find.text('Extracted from your notes'), findsOneWidget);
    expect(find.text('Generated with your API key'), findsNothing);
  });

  testWidgets('with a key, the screen says the answer is generated', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await pumpAskApp(
      tester,
      database: database,
      llm: FixedReplyLlm('The spare key is under the third flowerpot.'),
    );

    expect(find.text('Generated with your API key'), findsOneWidget);
    expect(find.text('Extracted from your notes'), findsNothing);

    expect(find.text('Add API key'), findsNothing);
  });

  testWidgets('the demo notice offers the existing API-key page', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await pumpAskApp(
      tester,
      database: database,
      llm: const ExtractiveLlmProvider(),
    );

    expect(find.textContaining('Demo mode'), findsNothing);
    expect(find.byIcon(LucideIcons.info), findsOneWidget);
    expect(find.text('Extracted from your notes'), findsOneWidget);
    expect(find.text('Add API key'), findsOneWidget);

    await tester.tap(find.text('Add API key'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(AnswerGenerationScreen), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(AskScreen), findsOneWidget);
  });

  testWidgets('send is disabled while an answer is in flight', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final llm = PendingLlm();
    await pumpAskApp(tester, database: database, llm: llm);

    await tester.enterText(find.byType(TextField).first, 'Where is the key?');
    await tester.pump();
    await tester.tap(find.widgetWithIcon(IconButton, LucideIcons.send));
    await tester.pump();
    expect(find.text('Thinking…'), findsOneWidget);

    final send = tester.widget<IconButton>(find.byType(IconButton));
    expect(send.onPressed, isNull);

    llm._controller.add(const Ok('Under the flowerpot [1].'));
    await llm.finish();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Answer'), findsOneWidget);
  });

  testWidgets('the result clears the floating navigation bar', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpAskScreen(
      tester,
      database: database,
      llm: FixedReplyLlm('Under the flowerpot [1].'),
    );

    final list = tester.widget<ListView>(
      find.descendant(
        of: find.byType(AskScreen),
        matching: find.byType(ListView),
      ),
    );
    final listRect = tester.getRect(find.byType(ListView).first);
    final barRect = tester.getRect(find.byType(GlassNavBar));
    final bottom = list.padding!.resolve(TextDirection.ltr).bottom;

    expect(bottom, greaterThanOrEqualTo(listRect.bottom - barRect.top));
  });

  testWidgets('a grounded answer shows its supporting source', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpAskScreen(
      tester,
      database: database,
      llm: FixedReplyLlm('Under the flowerpot [1].'),
    );

    expect(find.widgetWithText(AnswerPanel, 'Answer'), findsOneWidget);
    expect(find.text('Based on information in your notes.'), findsOneWidget);
    expect(find.text('Sources'), findsOneWidget);
    expect(find.text('1 cited note'), findsOneWidget);
    expect(find.text('House'), findsOneWidget);
    expect(find.text('Cited note · Saved October 3'), findsOneWidget);
    expect(find.textContaining('flowerpot'), findsWidgets);
    expect(find.text('Cited note · Saved October 3'), findsOneWidget);
    expect(find.text('1'), findsWidgets);

    expect(find.textContaining('never in the notes searched'), findsNothing);
  });

  testWidgets('a hallucinated citation is flagged as unsupported', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpAskScreen(
      tester,
      database: database,
      llm: FixedReplyLlm('The key is in the shed [7].'),
    );

    expect(find.textContaining('never in the notes searched'), findsOneWidget);
    expect(find.textContaining('[7]'), findsWidgets);
  });

  testWidgets('an uncited answer is marked untraceable', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpAskScreen(
      tester,
      database: database,
      llm: FixedReplyLlm('The key is somewhere in the house.'),
    );

    expect(find.textContaining('cites no passage'), findsOneWidget);
  });

  testWidgets('a refusal is shown as "not in your notes", not as an answer', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpAskScreen(
      tester,
      database: database,
      llm: FixedReplyLlm(notInNotesSentinel),
    );

    expect(find.textContaining('do not answer this'), findsOneWidget);

    expect(find.text(notInNotesSentinel), findsNothing);
  });

  testWidgets('a provider failure is reported', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpAskScreen(
      tester,
      database: database,
      llm: const FailingLlm(InvalidKeyFailure()),
    );

    expect(find.textContaining('API key was rejected'), findsOneWidget);
    expect(
      find.byType(AnswerPanel),
      findsNothing,
      reason: 'a failed request must not draw an empty sourced answer',
    );
    expect(find.text('Try again'), findsOneWidget);
  });

  group('an answer is shown as sourced only when it is', () {
    Finder sourcedChips() => find.byWidgetPredicate(
      (widget) => widget is CitationChip && widget.marker != null,
      description: 'a numbered CitationChip',
    );

    testWidgets('a cited answer shows the sourced affordance', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpAskScreen(
        tester,
        database: database,
        llm: FixedReplyLlm('Under the flowerpot [1].'),
      );

      expect(find.text('Based on information in your notes.'), findsOneWidget);
      expect(find.byType(AnswerSourceCard), findsOneWidget);
      expect(sourcedChips(), findsWidgets);
      expect(find.byType(AnswerUnsourcedNotice), findsNothing);
    });

    testWidgets('an uncited answer shows the unsourced one instead', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpAskScreen(
        tester,
        database: database,
        llm: FixedReplyLlm('The key is somewhere in the house.'),
      );

      expect(
        find.text('Based on information in your notes.'),
        findsNothing,
        reason: 'an uncited answer was presented with a citation affordance',
      );
      expect(find.byType(AnswerSourceCard), findsNothing);
      expect(sourcedChips(), findsNothing);
      expect(find.byType(AnswerUnsourcedNotice), findsOneWidget);
    });

    testWidgets('a hallucinated citation shows the unsourced one instead', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpAskScreen(
        tester,
        database: database,
        llm: FixedReplyLlm('The key is in the shed [7].'),
      );

      expect(find.text('Based on information in your notes.'), findsNothing);
      expect(find.byType(AnswerSourceCard), findsNothing);
      expect(sourcedChips(), findsNothing);
      expect(find.byType(AnswerUnsourcedNotice), findsOneWidget);
    });
  });
}
