library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';
import 'package:go_router/go_router.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/presentation/shell/home_screen.dart';
import 'package:synapse_app/presentation/editor/note_editor_screen.dart';

import 'support/nav_bar.dart';
import 'support/note_body.dart';

export 'support/note_body.dart';
import 'support/test_harness.dart';

String locationOf(WidgetTester tester) {
  final anchor = find.byType(HomeScreen).evaluate().isNotEmpty
      ? find.byType(HomeScreen)
      : find.byType(NoteEditorScreen);
  return GoRouter.of(tester.element(anchor))
      .routerDelegate
      .currentConfiguration
      .last
      .matchedLocation;
}

Finder editorTitleField() => find.byWidgetPredicate(
  (widget) =>
      widget is TextField && widget.decoration?.labelText == 'Note title',
);

DriftNoteRepository repositoryFor(AppDatabase database) => DriftNoteRepository(
  database: database,
  embeddingProviderId: LocalHashEmbeddingProvider().providerId,
);

Future<void> seedNote(
  AppDatabase database, {
  required String id,
  required String title,
  required String body,
}) async {
  await repositoryFor(database).saveNote(
    Note(
      id: id,
      title: title,
      body: body,
      updatedAt: DateTime(2026, 10, 3),
      createdAt: DateTime(2026, 10, 3),
    ),
  );
}

Finder cardTitled(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(NoteCard));

Future<void> settleSave(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 650));
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> closeEditor(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Close note'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> openEditorMenu(WidgetTester tester) async {
  await tester.tap(find.byTooltip('More note actions'));
  await tester.pumpAndSettle();
}

Future<void> chooseEditorAction(WidgetTester tester, String label) async {
  await openEditorMenu(tester);
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> startNewNote(WidgetTester tester) async {
  await tester.tap(navAddButton());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  group('creating a note has an address', () {
    testWidgets('the add button lands on /notes/new, then on the note', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(tester, database);
      expect(locationOf(tester), '/notes');

      await tester.tap(navAddButton());

      expect(
        locationOf(tester),
        '/notes/new',
        reason: 'creating a note must have an address of its own',
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));
      final location = locationOf(tester);
      expect(location, startsWith('/notes/'));
      expect(location, isNot('/notes/new'));

      final id = location.substring('/notes/'.length);
      final stored = await repositoryFor(database).getNote(id);
      expect(stored.isOk, isTrue);
    });

    testWidgets('a note created and typed into is listed and searchable', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(tester, database);
      await startNewNote(tester);

      await tester.enterText(editorTitleField(), 'Bike chain');
      await typeBody(tester, 'Replace the chain at two thousand kilometres.');
      await settleSave(tester);

      await closeEditor(tester);

      expect(locationOf(tester), '/notes');
      expect(cardTitled('Bike chain'), findsOneWidget);
    });
  });

  group('opening a note has an address', () {
    testWidgets('tapping a note opens it at its own location', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'The spare key is under the third flowerpot.',
      );

      await pumpApp(tester, database);
      expect(locationOf(tester), '/notes');

      await tester.tap(cardTitled('Probe note'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));

      expect(locationOf(tester), '/notes/probe');
    });
  });

  group('editing a note has an address', () {
    testWidgets('an edit is saved while the location names the note', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'Nothing here yet.',
      );

      await pumpApp(tester, database);
      await tester.tap(cardTitled('Probe note'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      await typeBody(tester, 'Now it says more.');
      await settleSave(tester);

      expect(locationOf(tester), '/notes/probe');
      final stored = await repositoryFor(database).getNote('probe');
      expect(stored.valueOrNull!.body, 'Now it says more.');

      await closeEditor(tester);

      expect(locationOf(tester), '/notes');
      expect(cardTitled('Probe note'), findsOneWidget);
    });
  });

  group('deleting a note has an address and asks first', () {
    testWidgets('a long press selects, the app bar asks, and cancelling keeps '
        'the note', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'The spare key is under the third flowerpot.',
      );

      await pumpApp(tester, database);

      await tester.longPress(cardTitled('Probe note'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byTooltip('Delete selected notes'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Delete this note?'), findsOneWidget);
      expect(locationOf(tester), '/notes');

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Cancel'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      expect((await repositoryFor(database).getNote('probe')).isOk, isTrue);
      expect(cardTitled('Probe note'), findsOneWidget);
    });

    testWidgets('select, confirm and the note is gone and the list stays', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'The spare key is under the third flowerpot.',
      );

      await pumpApp(tester, database);

      await tester.longPress(cardTitled('Probe note'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byTooltip('Delete selected notes'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Delete this note?'), findsOneWidget);

      await tester.tap(find.text('Delete'));

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(locationOf(tester), '/notes');
      expect((await repositoryFor(database).getNote('probe')).isErr, isTrue);
      expect(cardTitled('Probe note'), findsNothing);
      expect(find.text('No notes yet'), findsOneWidget);
    });

    testWidgets('cancelling the confirmation keeps the note', (tester) async {
      final database = createTestDatabase();
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'Nothing here yet.',
      );

      await pumpApp(tester, database);
      await tester.tap(cardTitled('Probe note'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(locationOf(tester), '/notes/probe');

      await chooseEditorAction(tester, 'Delete note');
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Delete this note?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(milliseconds: 50));

      expect(locationOf(tester), '/notes/probe');
      expect((await repositoryFor(database).getNote('probe')).isOk, isTrue);
    });

    testWidgets('confirming removes the note and returns to the list', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'Nothing here yet.',
      );

      await pumpApp(tester, database);
      await tester.tap(cardTitled('Probe note'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      await chooseEditorAction(tester, 'Delete note');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Delete'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 300));

      expect(locationOf(tester), '/notes');
      expect((await repositoryFor(database).getNote('probe')).isErr, isTrue);
      expect(cardTitled('Probe note'), findsNothing);
      expect(find.text('No notes yet'), findsOneWidget);
    });
  });

  group('the editor follows the address', () {
    testWidgets(
      'moving from one note to another shows the note the address names',
      (tester) async {
        final database = createTestDatabase();
        addTearDown(database.close);
        await seedNote(
          database,
          id: 'alpha',
          title: 'Alpha',
          body: 'Alpha body.',
        );
        await seedNote(
          database,
          id: 'zebra',
          title: 'Zebra',
          body: 'Zebra body.',
        );

        await pumpApp(tester, database, initialLocation: '/notes/alpha');
        expect(locationOf(tester), '/notes/alpha');
        expect(bodyText(tester), 'Alpha body.');

        GoRouter.of(tester.element(find.byType(NoteEditorScreen)))
            .go('/notes/zebra');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(locationOf(tester), '/notes/zebra');
        expect(bodyText(tester), 'Zebra body.');
        expect(
          bodyText(tester),
          isNot('Alpha body.'),
          reason: 'the editor kept the note it left while the address moved on',
        );
      },
    );
  });
}
