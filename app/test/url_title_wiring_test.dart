library;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/secret_store.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/presentation/settings/locale_providers.dart';

import 'support/nav_bar.dart';
import 'support/test_harness.dart';

class _TitleRecorder {
  final List<String?> labels = [];

  final List<Object?> colours = [];

  void start() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'SystemChrome.setApplicationSwitcherDescription') {
            final arguments = call.arguments as Map;
            labels.add(arguments['label'] as String?);
            colours.add(arguments['primaryColor']);
          }
          return null;
        });
  }

  void clear() {
    labels.clear();
    colours.clear();
  }

  void stop() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  }
}

void main() {
  testWidgets('the tab title changes with the destination', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final recorder = _TitleRecorder()..start();
    addTearDown(recorder.stop);

    await pumpApp(tester, database);

    await tapTab(tester, 'Ask');
    expect(recorder.labels.last, 'Ask · Synapse');

    recorder.clear();
    await tapTab(tester, 'Settings');
    expect(recorder.labels.last, 'Settings · Synapse');
  });

  testWidgets('the tab title is in the reader\'s language', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final store = InMemorySecretStore();
    await store.write(appLanguageStorageKey, 'fr');
    final recorder = _TitleRecorder()..start();
    addTearDown(recorder.stop);

    await pumpApp(
      tester,
      database,
      initialLocation: '/settings',
      secretStore: store,
    );

    expect(recorder.labels.last, 'Réglages · Synapse');

    recorder.clear();
    await tapTab(tester, 'Demander');
    expect(recorder.labels.last, 'Demander · Synapse');
  });

  testWidgets('a note opened over a page names the tab for the note', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await repositoryOf(createTestContainer(database)).saveNote(
      Note(
        id: 'house',
        title: 'House',
        body: 'The spare key is under the third flowerpot.',
        updatedAt: DateTime(2026, 10, 3),
        createdAt: DateTime(2026, 10, 3),
      ),
    );
    final recorder = _TitleRecorder()..start();
    addTearDown(recorder.stop);

    await pumpApp(tester, database);
    expect(recorder.labels.last, 'Notes · Synapse');

    await tester.tap(find.text('House'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(recorder.labels.last, 'Note · Synapse');

    recorder.clear();
    await tester.tap(find.byTooltip('Close note'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pump(const Duration(milliseconds: 50));
    expect(recorder.labels.last, 'Notes · Synapse');
  });

  testWidgets('a deep link to a note titles the tab for that note', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final recorder = _TitleRecorder()..start();
    addTearDown(recorder.stop);

    await pumpApp(tester, database, initialLocation: '/notes/house');

    expect(recorder.labels, isNotEmpty);
    expect(recorder.labels.last, 'Note · Synapse');
  });

  testWidgets('no title request names a screen the app is not on', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final recorder = _TitleRecorder()..start();
    addTearDown(recorder.stop);

    await pumpApp(tester, database, initialLocation: '/ask');

    expect(recorder.labels, isNotEmpty);
    expect(recorder.labels.toSet(), {'Ask · Synapse'});
  });

  testWidgets('an unknown deep link titles the tab for where it lands', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final recorder = _TitleRecorder()..start();
    addTearDown(recorder.stop);

    await pumpApp(tester, database, initialLocation: '/not-a-screen');

    expect(recorder.labels.last, 'Notes · Synapse');
  });

  testWidgets('a cold start opens the platform location, not the default', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final recorder = _TitleRecorder()..start();
    addTearDown(recorder.stop);

    tester.platformDispatcher.defaultRouteNameTestValue = '/ask';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);

    await pumpApp(tester, database, initialLocation: null);

    expect(find.text('Ask your notebook'), findsOneWidget);
    expect(find.text('No notes yet'), findsNothing);

    expect(recorder.labels, isNotEmpty);
    expect(recorder.labels.last, 'Ask · Synapse');
  });

  testWidgets('every title request carries the colour the platform needs', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final recorder = _TitleRecorder()..start();
    addTearDown(recorder.stop);

    await pumpApp(tester, database);
    await tapTab(tester, 'Settings');

    expect(recorder.labels, isNotEmpty);
    expect(
      recorder.colours,
      everyElement(isA<int>()),
      reason: 'a null colour is a PlatformException on Android',
    );
  });
}
