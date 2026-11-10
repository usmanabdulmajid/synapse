library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/secret_store.dart';
import 'package:synapse_app/l10n/l10n.dart';
import 'package:synapse_app/presentation/settings/locale_providers.dart';

import 'support/strings.dart';
import 'support/test_harness.dart';

const List<String> _codes = [
  'en',
  'fr',
  'es',
  'pt',
  'de',
  'ar',
  'sw',
  'zh',
  'ja',
];

Set<String> _keysOf(String path) {
  final map = jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
  return {
    for (final key in map.keys)
      if (!key.startsWith('@')) key,
  };
}

void main() {
  group('the ARB files', () {
    late final Set<String> template;

    setUpAll(() {
      template = _keysOf('lib/l10n/app_en.arb');
    });

    test('offer exactly the languages the picker does', () {
      expect({
        for (final locale in AppLocalizations.supportedLocales)
          locale.languageCode,
      }, _codes.toSet());
      expect({
        for (final locale in offeredLocales) locale.languageCode,
      }, _codes.toSet());
    });

    test('every locale carries every key', () {
      expect(template, isNotEmpty);
      for (final code in _codes) {
        final keys = _keysOf('lib/l10n/app_$code.arb');
        expect(
          keys.difference(template),
          isEmpty,
          reason: 'app_$code.arb has keys the template does not',
        );
        expect(
          template.difference(keys),
          isEmpty,
          reason: 'app_$code.arb is missing ${template.difference(keys)}',
        );
      }
    });

    test('no translation is empty', () {
      for (final code in _codes) {
        final map = jsonDecode(
          File('lib/l10n/app_$code.arb').readAsStringSync(),
        ) as Map<String, dynamic>;
        for (final entry in map.entries) {
          if (entry.key.startsWith('@')) continue;
          expect(
            (entry.value as String).trim(),
            isNotEmpty,
            reason: '${entry.key} is empty in $code',
          );
        }
      }
    });

    test('the generated delegates match the ARB files', () {
      final before = {
        for (final file in Directory('lib/l10n').listSync())
          if (file is File && file.path.endsWith('.dart'))
            file.path: file.readAsStringSync(),
      };
      final result = Process.runSync('flutter', ['gen-l10n']);
      if (result.exitCode != 0) {
        markTestSkipped('flutter gen-l10n could not run here');
        return;
      }
      for (final entry in before.entries) {
        expect(
          File(entry.key).readAsStringSync(),
          entry.value,
          reason: '${entry.key} is committed but stale',
        );
      }
    });
  });

  group('the app', () {
    testWidgets('declares every locale and a delegate for them', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await pumpApp(tester, database);

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.supportedLocales, AppLocalizations.supportedLocales);
      expect(
        app.localizationsDelegates,
        AppLocalizations.localizationsDelegates,
      );

      expect(
        Localizations.localeOf(tester.element(find.byType(Scaffold).first))
            .languageCode,
        'en',
      );
    });

    testWidgets('a saved language relabels the app', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final store = InMemorySecretStore();
      await store.write(appLanguageStorageKey, 'fr');

      await pumpApp(
        tester,
        database,
        initialLocation: '/settings',
        secretStore: store,
      );

      expect(
        Localizations.localeOf(tester.element(find.byType(Scaffold).first))
            .languageCode,
        'fr',
      );

      expect(find.text(englishStrings.settingsAppearance), findsNothing);
    });

    testWidgets('Arabic reads right to left', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final store = InMemorySecretStore();
      await store.write(appLanguageStorageKey, 'ar');

      await pumpApp(
        tester,
        database,
        initialLocation: '/settings',
        secretStore: store,
      );

      final direction = Directionality.of(
        tester.element(find.byType(Scaffold).first),
      );
      expect(direction, TextDirection.rtl);
    });

    testWidgets('the picker offers every supported language, and switches', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await pumpApp(tester, database, initialLocation: '/settings/language');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      for (final endonym in [
        'English',
        'Français',
        'Español',
        'Português',
        'Deutsch',
        'العربية',
        'Kiswahili',
        '中文',
        '日本語',
      ]) {
        await tester.scrollUntilVisible(
          find.text(endonym),
          120,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(endonym), findsOneWidget, reason: endonym);
      }

      await tester.ensureVisible(find.text('日本語'));
      await tester.pump();
      await tester.tap(find.text('日本語'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        Localizations.localeOf(tester.element(find.byType(Scaffold).first))
            .languageCode,
        'ja',
      );
    });

    test('the locale the app resolves is the platform\'s when unset', () {
      final french = resolvedAppLocale(
        null,
        platformLocales: const [Locale('fr', 'CA')],
      );
      expect(french, const Locale('fr'));
    });

    test(
      'an unsupported platform language resolves to the first supported',
      () {
        final resolved = resolvedAppLocale(
          null,
          platformLocales: const [Locale('ko')],
        );
        expect(resolved.languageCode, 'en');
      },
    );
  });
}
