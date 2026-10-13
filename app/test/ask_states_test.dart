library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/secret_store.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/repositories.dart';
import 'package:synapse_app/injection.dart';
import 'package:synapse_app/main.dart';

import 'support/test_harness.dart';

class IdleLlm implements LlmProvider {
  const IdleLlm();

  @override
  String get providerId => 'idle';

  @override
  Future<bool> isConfigured() async => true;

  @override
  Stream<Result<String>> streamCompletion(String prompt) =>
      const Stream.empty();
}

class SilentLlm implements LlmProvider {
  final _controller = StreamController<Result<String>>();

  @override
  String get providerId => 'silent';

  @override
  Future<bool> isConfigured() async => true;

  @override
  Stream<Result<String>> streamCompletion(String prompt) => _controller.stream;

  void dispose() => unawaited(_controller.close());
}

Future<void> pumpAskWith(
  WidgetTester tester,
  AppDatabase database, {
  required Future<LlmProvider> Function(Ref ref) llm,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        secretStoreProvider.overrideWithValue(InMemorySecretStore()),
        isPublicDemoProvider.overrideWithValue(false),
        activeLlmProvider.overrideWith(llm),
      ],
      child: const SynapseApp(initialLocation: '/ask'),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> ask(WidgetTester tester) async {
  await tester.enterText(
    find.byType(TextField).first,
    'Where is the spare key?',
  );
  await tester.testTextInput.receiveAction(TextInputAction.send);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  testWidgets('empty: the ask screen invites a question before one is asked', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpAskWith(tester, database, llm: (ref) async => const IdleLlm());

    expect(find.text('Ask your notebook'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Thinking…'), findsNothing);
  });

  testWidgets('loading: a question with no answer yet is not an empty card', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final llm = SilentLlm();
    addTearDown(llm.dispose);

    await repositoryOf(createTestContainer(database)).saveNote(
      Note(
        id: 'house',
        title: 'House',
        body: 'The spare key is under the third flowerpot.',
        updatedAt: DateTime(2026, 10, 3),
        createdAt: DateTime(2026, 10, 3),
      ),
    );

    await pumpAskWith(tester, database, llm: (ref) async => llm);
    await ask(tester);

    expect(find.text('Thinking…'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('Ask your notebook'), findsNothing);
  });

  testWidgets(
    'error: an answerer that cannot be built is shown, not a spinner',
    (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpAskWith(
        tester,
        database,

        llm: (ref) async => throw StateError('no answerer is configured'),
      );
      await ask(tester);

      expect(
        find.text('Could not read your notes. Restart the app.'),
        findsOneWidget,
        reason: 'the error state is not reachable, so it does not exist',
      );
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.text('Thinking…'), findsNothing);
    },
  );
}
