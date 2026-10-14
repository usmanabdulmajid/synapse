library;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsNode;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:synapse_app/presentation/shell/home_screen.dart';
import 'package:synapse_app/core/failure.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/repositories.dart';

import 'support/test_harness.dart';

class FailingNoteRepository implements NoteRepository {
  const FailingNoteRepository();

  @override
  Future<Result<List<Note>>> listNotes() async =>
      const Err(StorageFailure('the notes table could not be read'));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

String locationOf(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(HomeScreen)))
        .routerDelegate
        .currentConfiguration
        .uri
        .toString();

Finder destination(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

SemanticsNode destinationSemantics(WidgetTester tester, String label) =>
    tester.getSemantics(destination(label));

void expectShellFrame() {
  expect(find.byType(NavigationBar), findsOneWidget);
  expect(find.byType(AppBar), findsOneWidget);
}

void main() {
  group('route-driven destinations', () {
    testWidgets('moving between destinations changes the location', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(tester, database);
      expect(locationOf(tester), '/notes');

      await tester.tap(destination('Ask'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(locationOf(tester), '/ask');

      await tester.tap(destination('Settings'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(locationOf(tester), '/settings');

      await tester.tap(destination('Notes'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(locationOf(tester), '/notes');
    });
  });

  group('accessible controls', () {
    testWidgets('every control on the shell carries an accessible name', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(tester, database);

      for (final label in ['Notes', 'Ask', 'Settings']) {
        final name = destinationSemantics(
          tester,
          label,
        ).getSemanticsData().label;
        expect(
          name,
          isNotEmpty,
          reason: 'the "$label" destination has no accessible name',
        );
        expect(
          name,
          startsWith(label),
          reason: 'the "$label" destination is not named for what it shows',
        );
      }
      handle.dispose();
    });

    testWidgets('the selected destination is announced as selected', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(tester, database);

      expect(
        destinationSemantics(tester, 'Notes'),
        isSemantics(isSelected: true, hasTapAction: true),
      );
      expect(
        destinationSemantics(tester, 'Ask'),
        isSemantics(isSelected: false),
      );

      await tester.tap(destination('Ask'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        destinationSemantics(tester, 'Ask'),
        isSemantics(isSelected: true, hasTapAction: true),
      );
      expect(
        destinationSemantics(tester, 'Notes'),
        isSemantics(isSelected: false),
      );
      handle.dispose();
    });
  });

  group('loading, empty and error on the shell', () {
    testWidgets('loading is shown on the shell while the notes are read', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(tester, database, settle: false);

      expectShellFrame();
      expect(find.text('Synapse'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
    });

    testWidgets('empty is shown on the shell when the notebook has no notes', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(tester, database);

      expectShellFrame();
      expect(find.text('No notes yet'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('a storage failure surfaces as an error on the shell', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(
        tester,
        database,
        repository: const FailingNoteRepository(),
      );

      expectShellFrame();
      expect(
        find.text('Something went wrong'),
        findsOneWidget,
        reason: 'a storage failure must be visible, not a spinner forever',
      );
      expect(
        find.text('Could not read your notes. Restart the app.'),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('No notes yet'), findsNothing);
    });
  });
}
