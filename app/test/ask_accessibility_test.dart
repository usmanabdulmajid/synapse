library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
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

class SteppedLlm implements LlmProvider {
  final _controller = StreamController<Result<String>>();

  @override
  String get providerId => 'stepped';

  @override
  Future<bool> isConfigured() async => true;

  @override
  Stream<Result<String>> streamCompletion(String prompt) => _controller.stream;

  void emit(String text) => _controller.add(Ok(text));

  Future<void> finish() => _controller.close();

  void dispose() => unawaited(_controller.close());
}

void expectAnnounced(WidgetTester tester, Finder control, String name) {
  final data = tester.getSemantics(control).getSemanticsData();
  final announced = data.label.isNotEmpty ? data.label : data.tooltip;
  expect(
    announced,
    name,
    reason: 'the control is announced as "$announced" rather than "$name"',
  );
}

Future<SteppedLlm> pumpAsk(WidgetTester tester, AppDatabase database) async {
  await repositoryOf(createTestContainer(database)).saveNote(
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

  final llm = SteppedLlm();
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
  testWidgets('the question field and the ask control are each named', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final database = createTestDatabase();
    addTearDown(database.close);
    final llm = await pumpAsk(tester, database);
    addTearDown(llm.dispose);

    final field = find.byType(TextField);
    expectAnnounced(
      tester,
      find.descendant(of: field, matching: find.byType(EditableText)),
      'Ask your notes a question',
    );

    expectAnnounced(
      tester,
      find.widgetWithIcon(IconButton, LucideIcons.send),
      'Ask',
    );

    handle.dispose();
  });

  testWidgets('a cited source is one control with one name', (tester) async {
    final handle = tester.ensureSemantics();
    final database = createTestDatabase();
    addTearDown(database.close);
    final llm = await pumpAsk(tester, database);
    addTearDown(llm.dispose);

    await ask(tester);
    llm.emit('The spare key is under the flowerpot [1].');
    await llm.finish();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    final label = tester
        .getSemantics(find.byType(AnswerSourceCard))
        .getSemanticsData()
        .label;
    expect(label, contains('Move-in day'));
    expect(label, contains('flowerpot'));
    expect(label, contains('Citation 1'));
    expect(label, contains('Cited note'));
    expect(label, contains('Open note'));

    handle.dispose();
  });

  testWidgets('the answer region is a live region while it fills', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final database = createTestDatabase();
    addTearDown(database.close);
    final llm = await pumpAsk(tester, database);
    addTearDown(llm.dispose);

    await ask(tester);
    llm.emit('The spare key is ');
    await tester.pump();
    await tester.pump();

    final node = tester.getSemantics(
      find.descendant(
        of: find.byType(AnswerPanel),
        matching: find.byType(AnswerText),
      ),
    );
    final data = node.getSemanticsData();

    expect(
      data.flagsCollection.isLiveRegion,
      isTrue,
      reason: 'the answer region is not announced as it fills',
    );
    expect(
      data.label,
      'The spare key is ',
      reason: 'the announcement does not carry the text that has arrived',
    );

    await llm.finish();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    handle.dispose();
  });
}
