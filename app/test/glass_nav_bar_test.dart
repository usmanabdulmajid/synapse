library;

import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/accessibility.dart';
import 'support/nav_bar.dart';
import 'support/test_harness.dart';

String createdNoteLocation(WidgetTester tester) {
  final location = locationOf(tester);
  expect(
    location,
    startsWith('/notes/'),
    reason: 'the add button did not open a note; the location is $location',
  );
  expect(
    location,
    isNot('/notes/new'),
    reason: 'the create action never reached the note it made',
  );
  return location;
}

Future<void> tapAdd(WidgetTester tester) async {
  await tester.tap(navAddButton());

  expect(locationOf(tester), '/notes/new');
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  group('tapping a destination still navigates', () {
    testWidgets('each destination moves the location, and back again', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(tester, database);
      expect(locationOf(tester), '/notes');
      expect(navBar(), findsOneWidget);

      for (final (label, location) in [
        ('Ask', '/ask'),
        ('Settings', '/settings'),
        ('Notes', '/notes'),
      ]) {
        await tapTab(tester, label);
        expect(locationOf(tester), location);
      }
    });
  });

  group('the semantics Material used to provide', () {
    testWidgets('every destination is announced by name', (tester) async {
      final handle = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(tester, database);

      for (final label in ['Notes', 'Ask', 'Settings']) {
        final item = navDestination(label);
        expect(item, findsOneWidget, reason: 'no "$label" destination');
        expectAnnounced(tester, item, label);
        await expectFocusable(tester, item);
        expectMinimumTarget(tester, item);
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
        navDestinationData(tester, 'Notes').flagsCollection.isSelected,
        Tristate.isTrue,
      );
      expect(
        navDestinationData(tester, 'Ask').flagsCollection.isSelected,
        Tristate.isFalse,
      );

      await tapTab(tester, 'Ask');

      expect(
        navDestinationData(tester, 'Ask').flagsCollection.isSelected,
        Tristate.isTrue,
      );
      expect(
        navDestinationData(tester, 'Notes').flagsCollection.isSelected,
        Tristate.isFalse,
      );
      handle.dispose();
    });
  });

  group('the add button belongs to the shell', () {
    testWidgets('it carries a tooltip and no visible label', (tester) async {
      final handle = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(tester, database);

      final add = navAddButton();
      expect(add, findsOneWidget);
      expect(
        find.byTooltip(addButtonTooltip),
        findsOneWidget,
        reason: 'the add button carries no tooltip',
      );

      expect(
        find.descendant(of: add, matching: find.byType(Text)),
        findsNothing,
        reason: 'the add button carries a label; it is an icon button',
      );

      expectAnnounced(tester, add, 'New note');
      await expectFocusable(tester, add);
      expectMinimumTarget(tester, add);
      handle.dispose();
    });

    testWidgets('it is on screen on all three destinations', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(tester, database);

      for (final label in ['Notes', 'Ask', 'Settings']) {
        await tapTab(tester, label);
        expect(
          navAddButton(),
          findsOneWidget,
          reason: 'no add button on $label',
        );

        expect(navBar(), findsOneWidget);
      }
    });

    for (final label in ['Notes', 'Ask', 'Settings']) {
      testWidgets('it opens a new note from $label', (tester) async {
        final database = createTestDatabase();
        addTearDown(database.close);

        await pumpApp(tester, database);
        await tapTab(tester, label);
        expect(
          locationOf(tester),
          tabLocation(label),
          reason: 'the "$label" tab did not open its own destination',
        );

        await tapAdd(tester);
        createdNoteLocation(tester);
        expect(
          navBar(),
          findsNothing,
          reason: 'the editor covers the shell, so the bar should be gone',
        );

        final notes = await repositoryOf(createTestContainer(database))
            .listNotes();
        expect(notes.valueOrNull, hasLength(1));
      });
    }
  });
}
