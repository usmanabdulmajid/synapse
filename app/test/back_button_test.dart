library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:auto_route/auto_route.dart';
import 'package:synapse_app/app/back.dart';
import 'package:synapse_app/presentation/shell/home_screen.dart';
import 'package:synapse_app/presentation/editor/note_editor_screen.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/presentation/settings/settings_rows.dart';

import 'related_notes_screen_test.dart' show seedIndexed;
import 'support/test_harness.dart';

String locationOf(WidgetTester tester) {
  final anchor = find.byType(HomeScreen).evaluate().isNotEmpty
      ? find.byType(HomeScreen)
      : find.byType(NoteEditorScreen).evaluate().isNotEmpty
      ? find.byType(NoteEditorScreen)
      : find.byType(Scaffold);
  return AutoRouter.of(tester.element(anchor)).currentUrl;
}

Future<bool> pressBack(WidgetTester tester) => tester.binding.handlePopRoute();

Future<void> settleAfterBack(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> seedNote(AppDatabase database, String id) =>
    repositoryOf(createTestContainer(database)).saveNote(
      Note(
        id: id,
        title: 'House',
        body: 'The spare key is under the third flowerpot.',
        updatedAt: DateTime(2026, 10, 3),
        createdAt: DateTime(2026, 10, 3),
      ),
    );

void main() {
  testWidgets('with a note open, back returns to the notes list', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(database, 'house');

    await pumpApp(tester, database);
    await tester.tap(find.text('House'));
    await settleAfterBack(tester);
    expect(locationOf(tester), '/notes/house');

    await pressBack(tester);
    await settleAfterBack(tester);

    expect(locationOf(tester), '/notes');
    expect(find.text('No notes yet'), findsNothing);
    expect(find.text('House'), findsOneWidget);
  });

  testWidgets('a note opened by a cold deep link also returns to the list', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(database, 'house');

    await pumpApp(tester, database, initialLocation: '/notes/house');
    expect(locationOf(tester), '/notes/house');

    await pressBack(tester);
    await settleAfterBack(tester);

    expect(locationOf(tester), '/notes');
    expect(find.text('House'), findsOneWidget);
  });

  testWidgets('from the ask screen, back goes to the notes list', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database, initialLocation: '/ask');
    expect(locationOf(tester), '/ask');

    await pressBack(tester);
    await settleAfterBack(tester);

    expect(locationOf(tester), '/notes');
    expect(find.text('No notes yet'), findsOneWidget);
  });

  testWidgets('from settings, back goes to the notes list', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database, initialLocation: '/settings');
    expect(locationOf(tester), '/settings');

    await pressBack(tester);
    await settleAfterBack(tester);

    expect(locationOf(tester), '/notes');
    expect(find.text('No notes yet'), findsOneWidget);
  });

  testWidgets('from a settings page, back returns to the overview', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database, initialLocation: '/settings');
    await tester.tap(find.widgetWithText(SettingsRow, 'Answer generation'));
    await settleAfterBack(tester);
    expect(locationOf(tester), '/settings/answer');

    await pressBack(tester);
    await settleAfterBack(tester);

    expect(locationOf(tester), '/settings');
    expect(find.text('Configure your notebook.'), findsOneWidget);
  });

  testWidgets('a cold settings page goes back to the overview', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database, initialLocation: '/settings/data');
    expect(locationOf(tester), '/settings/data');

    await pressBack(tester);
    await settleAfterBack(tester);

    expect(locationOf(tester), '/settings');
    expect(find.text('Configure your notebook.'), findsOneWidget);
  });

  testWidgets('with a dialog open, back dismisses it and moves nothing', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(database, 'house');

    await pumpApp(tester, database);
    expect(locationOf(tester), '/notes');

    await tester.longPress(find.text('House'));
    await settleAfterBack(tester);
    expect(find.text('1 selected'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete selected notes'));
    await settleAfterBack(tester);
    expect(find.text('Delete this note?'), findsOneWidget);

    final router = AutoRouter.of(tester.element(find.byType(HomeScreen))).root;
    expect(
      handleBack(router),
      isTrue,
      reason: 'a dialog is popped, not navigated away from',
    );
    await settleAfterBack(tester);
    expect(locationOf(tester), '/notes');

    expect(find.text('Delete this note?'), findsNothing);
    expect(find.text('1 selected'), findsOneWidget);

    await pressBack(tester);
    await settleAfterBack(tester);

    expect(find.widgetWithText(AppBar, 'Notes'), findsOneWidget);
    expect(
      locationOf(tester),
      '/notes',
      reason: 'dismissing selection is not navigation',
    );
    expect(find.text('House'), findsOneWidget);
  });

  group('from the notes list', () {
    testWidgets('back leaves the app', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      var leftTheApp = false;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemNavigator.pop') leftTheApp = true;
          return null;
        },
      );

      await pumpApp(tester, database);
      expect(locationOf(tester), '/notes');

      await pressBack(tester);
      await settleAfterBack(tester);

      expect(
        leftTheApp,
        isTrue,
        reason: 'the default destination has nothing left to go back to',
      );
    });

    testWidgets('with search open, back closes search instead of leaving', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, 'house');

      var leftTheApp = false;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemNavigator.pop') leftTheApp = true;
          return null;
        },
      );

      await pumpApp(tester, database);
      await tester.tap(find.byTooltip('Search'));
      await tester.pump();
      expect(find.byType(TextField), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'house');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final handled = await pressBack(tester);
      await settleAfterBack(tester);

      expect(handled, isTrue);
      expect(leftTheApp, isFalse);
      expect(find.byTooltip('Close search'), findsNothing);
      expect(find.byTooltip('Search'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('House'), findsOneWidget);
      expect(locationOf(tester), '/notes');
    });

    testWidgets(
      'a note opened from search closes back onto it, and the next back closes '
      'search rather than leaving',
      (tester) async {
        final database = createTestDatabase();
        addTearDown(database.close);

        await seedIndexed(createTestContainer(database), [
          Note(
            id: 'house',
            title: 'House',
            body: 'The spare key is under the third flowerpot.',
            updatedAt: DateTime(2026, 10, 3),
            createdAt: DateTime(2026, 10, 3),
          ),
        ]);

        var leftTheApp = false;
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async {
            if (call.method == 'SystemNavigator.pop') leftTheApp = true;
            return null;
          },
        );

        await pumpApp(tester, database);
        await tester.tap(find.byTooltip('Search'));
        await tester.pump();
        await tester.enterText(find.byType(TextField), 'house');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        await tester.tap(find.text('House'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 700));
        expect(find.byType(NoteEditorScreen), findsOneWidget);

        await pressBack(tester);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 700));
        expect(find.byType(NoteEditorScreen), findsNothing);
        expect(find.byType(TextField), findsOneWidget);
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller?.text,
          'house',
        );

        final handled = await pressBack(tester);
        await settleAfterBack(tester);

        expect(handled, isTrue);
        expect(leftTheApp, isFalse);
        expect(find.byType(TextField), findsNothing);
        expect(find.byTooltip('Close search'), findsNothing);
        expect(find.byTooltip('Search'), findsOneWidget);
        expect(locationOf(tester), '/notes');
      },
    );

    testWidgets('back is declined rather than answered with a move', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(tester, database);

      expect(await pressBack(tester), isFalse);
    });
  });

  testWidgets('the handler answers only where there is somewhere to go', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database, initialLocation: '/ask');
    expect(await pressBack(tester), isTrue);
    expect(locationOf(tester), '/notes');
  });
}
