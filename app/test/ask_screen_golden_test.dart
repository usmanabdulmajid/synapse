@Tags(['golden'])
library;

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

import 'support/golden_support.dart';
import 'support/test_harness.dart';

class _DemoReplyLlm implements LlmProvider {
  const _DemoReplyLlm();

  @override
  String get providerId => 'extractive-demo';

  @override
  Future<bool> isConfigured() async => true;

  @override
  Stream<Result<String>> streamCompletion(String prompt) async* {
    yield const Ok(
      'The spare key is under the flowerpot [1]. The shed key is in the tin '
      '[2].',
    );
  }
}

const double _phoneWidth = 390;
const double _phoneHeight = 844;

void useGoldenPhone(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(_phoneWidth, _phoneHeight);
  addTearDown(tester.view.reset);
}

Future<void> seedNotebook(AppDatabase database) async {
  final repository = repositoryOf(createTestContainer(database));
  await repository.saveNote(
    Note(
      id: 'house',
      title: 'House access details',
      body:
          'The spare key is under the flowerpot by the front door. The alarm '
          'code is 4417.',
      updatedAt: DateTime(2026, 10, 21),
      createdAt: DateTime(2026, 10, 21),
      paper: 'pink',
    ),
  );
  await repository.saveNote(
    Note(
      id: 'bike',
      title: 'Bike notes',
      body:
          'The shed key is in the tin behind the bike chain oil. The chain '
          'needs oil every month.',
      updatedAt: DateTime(2026, 10, 20),
      createdAt: DateTime(2026, 10, 20),
      paper: 'blue',
    ),
  );
  await repository.saveNote(
    Note(
      id: 'shed',
      title: 'Shed notes',
      body: 'The shed lock is stiff and the spare key is in the tin.',
      updatedAt: DateTime(2026, 10, 19),
      createdAt: DateTime(2026, 10, 19),
      paper: 'sage',
    ),
  );
}

Future<void> pumpAsk(
  WidgetTester tester,
  AppDatabase database, {
  required Brightness brightness,
}) async {
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        secretStoreProvider.overrideWithValue(InMemorySecretStore()),
        isPublicDemoProvider.overrideWithValue(false),
        activeLlmProvider.overrideWith((ref) async => const _DemoReplyLlm()),
      ],
      child: const SynapseApp(initialLocation: '/ask'),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> ask(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).first, 'Where are the keys?');
  await tester.testTextInput.receiveAction(TextInputAction.send);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    ensureGoldenDirectory();
    await loadTestFonts();
  });

  for (final brightness in Brightness.values) {
    final mode = brightness.name;

    testWidgets('the Ask result — $mode', (tester) async {
      useGoldenPhone(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNotebook(database);
      await pumpAsk(tester, database, brightness: brightness);
      await ask(tester);

      expect(find.byType(AnswerSourceCard), findsNWidgets(2));
      expect(find.byType(CitationMarker), findsNWidgets(2));
      expect(find.text('View 1 other retrieved note'), findsOneWidget);
      expect(find.textContaining('Demo mode'), findsOneWidget);

      await expectLater(
        find.byType(SynapseApp),
        matchesGoldenFile('goldens/ask_result_$mode.png'),
      );
    });

    testWidgets('the Ask composer empty — $mode', (tester) async {
      useGoldenPhone(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNotebook(database);
      await pumpAsk(tester, database, brightness: brightness);

      expect(find.text('Ask your notebook'), findsOneWidget);
      expect(find.text('Answer'), findsNothing);
      expect(find.text('Sources'), findsNothing);
      expect(find.textContaining('Demo mode'), findsOneWidget);

      await expectLater(
        find.byType(SynapseApp),
        matchesGoldenFile('goldens/ask_empty_$mode.png'),
      );
    });
  }
}
