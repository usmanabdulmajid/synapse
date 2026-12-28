@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/secret_store.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/repositories.dart';
import 'package:synapse_app/main.dart';
import 'package:synapse_app/presentation/settings/appearance_providers.dart';
import 'package:synapse_app/presentation/settings/appearance_switcher.dart';

import 'support/golden_support.dart';
import 'support/test_harness.dart';

const double _phoneWidth = 390;
const double _phoneHeight = 780;

void useGoldenPhone(
  WidgetTester tester, {
  Brightness brightness = Brightness.light,
}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(_phoneWidth, _phoneHeight);
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
}

Finder theScreen() => find.byType(SynapseApp);

Future<void> openPage(
  WidgetTester tester,
  AppDatabase database,
  String location, {
  Brightness brightness = Brightness.light,
  SecretStore? store,
}) async {
  useGoldenPhone(tester, brightness: brightness);
  await pumpApp(
    tester,
    database,
    initialLocation: location,
    secretStore: store,
  );

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> record(WidgetTester tester, String name) async {
  await expectLater(theScreen(), matchesGoldenFile('goldens/$name'));
}

Future<void> seedOneNote(AppDatabase database) async {
  await repositoryOf(createTestContainer(database)).saveNote(
    Note(
      id: 'probe',
      title: 'Probe note',
      body: 'The spare key is under the third flowerpot.',
      updatedAt: DateTime(2026, 10, 3),
      createdAt: DateTime(2026, 10, 3),
    ),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    ensureGoldenDirectory();
    await loadTestFonts();
  });

  testWidgets('the overview is a directory in light mode', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await openPage(tester, database, '/settings');

    for (final title in [
      'Answer generation',
      'Search & indexing',
      'Notebook & data',
      'Privacy & storage',
      'How Synapse works',
      'Advanced / Demo',
    ]) {
      expect(find.text(title), findsOneWidget, reason: title);
    }
    expect(find.text('Save key'), findsNothing);

    await record(tester, 'settings_overview_light.png');
  });

  testWidgets('the overview is a directory in dark mode', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await openPage(tester, database, '/settings', brightness: Brightness.dark);

    expect(find.text('Configure your notebook.'), findsOneWidget);
    expect(find.text('Advanced / Demo'), findsOneWidget);

    await record(tester, 'settings_overview_dark.png');
  });

  testWidgets('the overview with the Light preference selected', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final store = InMemorySecretStore();
    await store.write(appearanceThemeStorageKey, 'light');

    await openPage(
      tester,
      database,
      '/settings',
      brightness: Brightness.dark,
      store: store,
    );

    expect(
      Theme.of(tester.element(find.byType(ThemeModeSwitcher))).brightness,
      Brightness.light,
    );
    expect(find.text('Appearance'), findsOneWidget);

    await record(tester, 'settings_overview_light_preference.png');
  });

  testWidgets('the overview with the Dark preference selected', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final store = InMemorySecretStore();
    await store.write(appearanceThemeStorageKey, 'dark');

    await openPage(
      tester,
      database,
      '/settings',
      brightness: Brightness.light,
      store: store,
    );

    expect(
      Theme.of(tester.element(find.byType(ThemeModeSwitcher))).brightness,
      Brightness.dark,
    );
    expect(find.text('Appearance'), findsOneWidget);

    await record(tester, 'settings_overview_dark_preference.png');
  });

  testWidgets('the language picker is one surface of ten rows', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await openPage(tester, database, '/settings/language');

    expect(find.text('System default'), findsOneWidget);
    expect(find.text('Français'), findsOneWidget);
    expect(find.text('العربية'), findsOneWidget);
    expect(find.textContaining('9 languages'), findsOneWidget);

    await record(tester, 'language_page_light.png');
  });

  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('how it works reads as a page, in $brightness', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await openPage(
        tester,
        database,
        '/settings/how-it-works',
        brightness: brightness,
      );

      expect(find.text('Two ways to answer'), findsOneWidget);
      expect(find.text('Add an API key'), findsOneWidget);

      await record(tester, 'settings_how_it_works_${brightness.name}.png');
    });
  }

  testWidgets('answer generation shows the key form and its state', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await openPage(tester, database, '/settings/answer');

    expect(find.text('API key'), findsOneWidget);
    expect(find.text('Save key'), findsOneWidget);
    expect(find.textContaining('No key saved'), findsOneWidget);

    await record(tester, 'settings_answer_light.png');
  });

  testWidgets('answer generation is legible in dark mode', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await openPage(
      tester,
      database,
      '/settings/answer',
      brightness: Brightness.dark,
    );

    expect(find.text('API key'), findsOneWidget);
    expect(find.text('Save key'), findsOneWidget);

    await record(tester, 'settings_answer_dark.png');
  });

  testWidgets('saving a key shows a confirmation dialog', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await openPage(tester, database, '/settings/answer');

    await tester.enterText(find.byType(TextField), 'gsk_test_key');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save key'));
    await tester.pumpAndSettle();

    final dialog = find.byType(AlertDialog);
    expect(dialog, findsOneWidget);
    expect(
      find.descendant(of: dialog, matching: find.textContaining('Key saved')),
      findsOneWidget,
    );

    await record(tester, 'settings_answer_saved_light.png');
  });

  testWidgets('search & indexing shows the status and the action', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedOneNote(database);

    await openPage(tester, database, '/settings/indexing');

    expect(find.textContaining('1 passage still to index'), findsOneWidget);
    expect(find.text('Index now'), findsOneWidget);

    await record(tester, 'settings_indexing_light.png');
  });

  testWidgets('notebook & data separates backup from clearing', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedOneNote(database);

    await openPage(tester, database, '/settings/data');

    expect(find.text('Backup & restore'), findsOneWidget);
    expect(find.text('Manage notes'), findsOneWidget);
    expect(find.text('Clear all notes'), findsOneWidget);
    expect(find.textContaining('This would export 1 note'), findsOneWidget);

    await record(tester, 'settings_data_light.png');
  });

  testWidgets('privacy & storage is informational and quiet', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await openPage(tester, database, '/settings/privacy');

    expect(find.text('Where your notes live'), findsOneWidget);
    expect(find.text('Where your API key lives'), findsOneWidget);

    await record(tester, 'settings_privacy_light.png');
  });

  testWidgets('advanced / demo is quieter than the everyday pages', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await openPage(tester, database, '/settings/advanced');

    expect(find.text('Sample notes'), findsOneWidget);
    expect(find.text('Load sample notes'), findsOneWidget);
    expect(find.text('Replace with sample notes'), findsOneWidget);

    await record(tester, 'settings_advanced_light.png');
  });
}
