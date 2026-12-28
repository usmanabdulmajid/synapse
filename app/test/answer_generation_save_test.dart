library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/secret_store.dart';
import 'package:synapse_app/injection.dart';

import 'support/test_harness.dart';

const String _savedKey = 'gsk_test_key';

Future<InMemorySecretStore> storeWith({String? key}) async {
  final store = InMemorySecretStore();
  if (key != null) await store.write(apiKeyStorageKey, key);
  return store;
}

Finder apiKeyField() => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == 'API key',
);

Finder saveButton() => find.widgetWithText(FilledButton, 'Save key');

EditableText apiKeyEditable(WidgetTester tester) => tester.widget<EditableText>(
  find.descendant(of: apiKeyField(), matching: find.byType(EditableText)),
);

void main() {
  testWidgets('save is disabled until the field differs from the saved key', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(
      tester,
      database,
      initialLocation: '/settings/answer',
      secretStore: await storeWith(key: _savedKey),
    );

    FilledButton save() => tester.widget<FilledButton>(saveButton());
    expect(save().onPressed, isNull);
    expect(tester.widget<TextField>(apiKeyField()).controller?.text, _savedKey);

    await tester.enterText(apiKeyField(), 'gsk_changed');
    await tester.pump();

    expect(save().onPressed, isNotNull);

    await tester.enterText(apiKeyField(), _savedKey);
    await tester.pump();

    expect(save().onPressed, isNull);
  });

  testWidgets(
    'saving confirms the key, closes the keyboard and disables save',
    (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final store = await storeWith();

      await pumpApp(
        tester,
        database,
        initialLocation: '/settings/answer',
        secretStore: store,
      );

      await tester.tap(apiKeyField());
      await tester.pump();
      expect(apiKeyEditable(tester).focusNode.hasFocus, isTrue);

      await tester.enterText(apiKeyField(), 'gsk_new_key');
      await tester.pump();

      await tester.tap(saveButton());
      await tester.pumpAndSettle();

      expect(await store.read(apiKeyStorageKey), 'gsk_new_key');
      final dialog = find.byType(AlertDialog);
      expect(dialog, findsOneWidget);
      expect(
        find.descendant(of: dialog, matching: find.textContaining('Key saved')),
        findsOneWidget,
      );
      expect(apiKeyEditable(tester).focusNode.hasFocus, isFalse);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(tester.widget<FilledButton>(saveButton()).onPressed, isNull);

      await tester.tap(find.widgetWithText(TextButton, 'OK'));
      await tester.pumpAndSettle();

      expect(dialog, findsNothing);
    },
  );

  testWidgets('removing the key clears it and confirms the removal', (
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

    await tester.enterText(apiKeyField(), '');
    await tester.pump();

    await tester.tap(saveButton());
    await tester.pumpAndSettle();

    expect(await store.read(apiKeyStorageKey), isNull);
    final dialog = find.byType(AlertDialog);
    expect(dialog, findsOneWidget);
    expect(
      find.descendant(of: dialog, matching: find.textContaining('Key removed')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dialog, matching: find.textContaining('Key saved')),
      findsNothing,
    );
  });
}
