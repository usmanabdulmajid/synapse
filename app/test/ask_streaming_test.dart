library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/secret_store.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/repositories.dart';
import 'package:synapse_app/injection.dart';
import 'package:synapse_app/main.dart';

import 'support/test_harness.dart';

class GatedLlm implements LlmProvider {
  final _controller = StreamController<Result<String>>();

  @override
  String get providerId => 'gated';

  @override
  Future<bool> isConfigured() async => true;

  @override
  Stream<Result<String>> streamCompletion(String prompt) => _controller.stream;

  void emit(String text) => _controller.add(Ok(text));

  Future<void> finish() => _controller.close();

  void dispose() => unawaited(_controller.close());
}

Future<GatedLlm> pumpAsk(WidgetTester tester, AppDatabase database) async {
  final repository = repositoryOf(createTestContainer(database));
  await repository.saveNote(
    Note(
      id: 'house',
      title: 'Move-in day',
      body:
          'Front door code is 4417. The spare key is under the third '
          'flowerpot on the left, behind the lavender.',
      updatedAt: DateTime(2026, 10, 3),
      createdAt: DateTime(2026, 10, 3),
    ),
  );

  final llm = GatedLlm();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        secretStoreProvider.overrideWithValue(InMemorySecretStore()),
        isPublicDemoProvider.overrideWithValue(false),
        activeLlmProvider.overrideWith((ref) async => llm),
      ],
      child: const SynapseApp(initialLocation: '/ask'),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  return llm;
}

Future<void> ask(WidgetTester tester, String question) async {
  await tester.enterText(find.byType(TextField).first, question);
  await tester.testTextInput.receiveAction(TextInputAction.send);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  testWidgets('partial text is visible before the answer is complete', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final llm = await pumpAsk(tester, database);
    addTearDown(llm.dispose);

    await ask(tester, 'Where is the spare key?');

    expect(find.text('Thinking…'), findsOneWidget);

    llm.emit('The spare key is ');
    await tester.pump();
    await tester.pump();

    expect(
      find.descendant(
        of: find.byType(AnswerPanel),
        matching: find.text('The spare key is '),
      ),
      findsOneWidget,
    );

    expect(find.text('Based on information in your notes.'), findsNothing);
    expect(find.byType(AnswerSourceCard), findsNothing);
    expect(find.text('Sources'), findsNothing);

    llm.emit('under the flowerpot [1].');
    await llm.finish();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(
      find.textContaining('The spare key is under the flowerpot'),
      findsOneWidget,
    );

    expect(find.text('Based on information in your notes.'), findsOneWidget);
    expect(find.byType(AnswerSourceCard), findsOneWidget);
    expect(find.text('Cited note · Saved October 3'), findsOneWidget);
  });
}
