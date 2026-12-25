library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/data/secret_store.dart';
import 'package:synapse_app/injection.dart';
import 'package:synapse_app/presentation/settings/answer_generation_screen.dart';
import 'package:synapse_app/presentation/settings/settings_rows.dart';

import 'support/test_harness.dart';

const String _savedKey = 'gsk_test_key';

const String _enabledKey = 'answer_generation_enabled';

class _ReadFailingStore extends InMemorySecretStore {
  @override
  Future<String?> read(String key) async =>
      throw StateError('the test store could not be read');
}

Future<InMemorySecretStore> storeWith({String? key, String? enabled}) async {
  final store = InMemorySecretStore();
  if (key != null) await store.write(apiKeyStorageKey, key);
  if (enabled != null) await store.write(_enabledKey, enabled);
  return store;
}

Switch answerSwitch(WidgetTester tester) =>
    tester.widget<Switch>(find.byType(Switch));

Finder apiKeyField() => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == 'API key',
);

void main() {
  group('the model binding', () {
    test('a saved key alone turns generation on', () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          secretStoreProvider.overrideWithValue(
            await storeWith(key: _savedKey),
          ),
          isPublicDemoProvider.overrideWithValue(false),
        ],
      );
      addTearDown(container.dispose);

      final llm = await container.read(activeLlmProvider.future);

      expect(llm, isA<OpenAiCompatibleLlmProvider>());
    });

    test('a saved key with generation off still extracts', () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          secretStoreProvider.overrideWithValue(
            await storeWith(key: _savedKey, enabled: 'false'),
          ),
          isPublicDemoProvider.overrideWithValue(false),
        ],
      );
      addTearDown(container.dispose);

      final llm = await container.read(activeLlmProvider.future);

      expect(llm, isA<ExtractiveLlmProvider>());
    });

    test('a storage read error does not turn generation on', () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          secretStoreProvider.overrideWithValue(_ReadFailingStore()),
          isPublicDemoProvider.overrideWithValue(false),
        ],
      );
      addTearDown(container.dispose);

      expect(
        await container.read(answerGenerationEnabledProvider.future),
        isFalse,
        reason:
            'a read failure must choose local answers, not an external call',
      );
    });
  });

  group('the Answer generation page', () {
    testWidgets('the switch is on by default', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(
        tester,
        database,
        initialLocation: '/settings/answer',
        secretStore: await storeWith(),
      );

      expect(answerSwitch(tester).value, isTrue);
      expect(
        find.text('On. Save a key below to have a model write your answers.'),
        findsOneWidget,
      );
    });

    testWidgets('a saved off preference is shown off on the next visit', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(
        tester,
        database,
        initialLocation: '/settings/answer',
        secretStore: await storeWith(key: _savedKey, enabled: 'false'),
      );

      expect(answerSwitch(tester).value, isFalse);
      expect(
        find.text(
          'Off. Answers are extracted from your notes, even when a key is saved.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('the switch is one named control carrying its own state', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(
        tester,
        database,
        initialLocation: '/settings/answer',
        secretStore: await storeWith(),
      );

      SettingsRow row() => tester.widget<SettingsRow>(find.byType(SettingsRow));
      expect(row().title, 'Use answer generation');
      final on = tester
          .getSemantics(find.byType(SettingsRow))
          .getSemanticsData();
      expect(on.label, contains('Use answer generation'));
      expect(on.label, contains('On. Save a key below'));
      expect(on.flagsCollection.isToggled.toBoolOrNull(), isTrue);

      await tester.tap(find.byType(Switch));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final off = tester
          .getSemantics(find.byType(SettingsRow))
          .getSemanticsData();
      expect(off.label, contains('Off. Answers are extracted'));
      expect(off.flagsCollection.isToggled.toBoolOrNull(), isFalse);
      handle.dispose();
    });

    testWidgets('turning it off keeps the key and persists the choice', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final store = await storeWith(key: _savedKey);

      await pumpApp(
        tester,
        database,
        initialLocation: '/settings/answer',
        secretStore: store,
      );

      expect(answerSwitch(tester).value, isTrue);
      expect(
        find.text('On. Answers are written by a model with your saved key.'),
        findsOneWidget,
      );

      await tester.tap(find.byType(Switch));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(answerSwitch(tester).value, isFalse);
      expect(await store.read(_enabledKey), 'false');

      expect(await store.read(apiKeyStorageKey), _savedKey);
      expect(
        tester.widget<TextField>(apiKeyField()).controller?.text,
        _savedKey,
      );
    });
  });

  group('the Ask screen', () {
    testWidgets('with a key and generation off it names the state and offers '
        'Enable', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(
        tester,
        database,
        initialLocation: '/ask',
        secretStore: await storeWith(key: _savedKey, enabled: 'false'),
      );

      expect(find.text('Answer generation is not active'), findsOneWidget);
      expect(find.text('Extracted from your notes'), findsNothing);
      expect(find.text('Generated with your API key'), findsNothing);

      await tester.tap(find.text('Enable'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(AnswerGenerationScreen), findsOneWidget);
    });

    testWidgets(
      'with a key and generation on it says the answer is generated',
      (tester) async {
        final database = createTestDatabase();
        addTearDown(database.close);

        await pumpApp(
          tester,
          database,
          initialLocation: '/ask',
          secretStore: await storeWith(key: _savedKey),
        );

        expect(find.text('Generated with your API key'), findsOneWidget);
        expect(find.text('Answer generation is not active'), findsNothing);
        expect(find.text('Enable'), findsNothing);
      },
    );
  });
}
