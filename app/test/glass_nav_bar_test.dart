library;

import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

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

    testWidgets('the inactive destinations are named with no text drawn', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(tester, database);

      for (final label in ['Ask', 'Settings']) {
        final item = navDestination(label);
        expect(
          find.descendant(of: item, matching: find.byType(Text)),
          findsNothing,
          reason: '"$label" draws a label; only the current one should',
        );
        expectAnnounced(tester, item, label);
      }

      expect(
        find.descendant(of: navDestination('Ask'), matching: find.byType(Text)),
        findsNothing,
      );
      handle.dispose();
    });

    testWidgets('only the current destination draws its label, beside its '
        'icon', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(tester, database);

      final selected = navDestination('Notes');
      expect(
        find.descendant(of: selected, matching: find.byType(Text)),
        findsOneWidget,
        reason: 'the current destination draws no label',
      );

      final glyph = tester.getCenter(
        find.descendant(of: selected, matching: find.byType(Icon)),
      );
      final label = tester.getCenter(
        find.descendant(of: selected, matching: find.byType(Text)),
      );
      expect(
        label.dy,
        closeTo(glyph.dy, 1),
        reason:
            'the label is not beside the icon; it is at dy '
            '${label.dy} against the glyph at ${glyph.dy}',
      );
      expect(
        label.dx,
        greaterThan(glyph.dx),
        reason: 'the label should be to the right of the icon',
      );

      for (final label in ['Ask', 'Settings']) {
        expect(
          find.descendant(
            of: navDestination(label),
            matching: find.byType(Text),
          ),
          findsNothing,
        );
      }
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

  group('the bar is two ends of one row', () {
    Widget bar() => MaterialApp(
      theme: SynapseTheme.light,
      home: Scaffold(
        bottomNavigationBar: GlassNavBar(
          items: const [
            GlassNavItem(icon: LucideIcons.file_text, label: 'Notes'),
            GlassNavItem(icon: LucideIcons.messages_square, label: 'Ask'),
            GlassNavItem(icon: LucideIcons.settings, label: 'Settings'),
          ],
          selectedIndex: 0,
          onSelect: (_) {},
          onAddNote: () {},
        ),
      ),
    );

    Finder barRow() => find
        .descendant(of: navBar(), matching: find.byType(ConstrainedBox))
        .first;

    Future<double> leftoverBetweenEnds(
      WidgetTester tester,
      Size viewport,
    ) async {
      await tester.binding.setSurfaceSize(viewport);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(bar());
      await tester.pump();
      final nav = tester.getRect(find.byKey(navDestinationsKey));
      final add = tester.getRect(navAddButton());
      return add.left - nav.right;
    }

    testWidgets('the two controls are pushed apart, not laid side by side', (
      tester,
    ) async {
      const phone = Size(390, 844);
      final leftover = await leftoverBetweenEnds(tester, phone);

      final row = tester.getRect(barRow());
      final nav = tester.getRect(find.byKey(navDestinationsKey));
      final add = tester.getRect(navAddButton());

      expect(nav.left, closeTo(row.left, 0.5));
      expect(add.right, closeTo(row.right, 0.5));

      expect(
        leftover,
        greaterThan(SynapseGlass.gap),
        reason: 'the ends are still adjacent; the leftover is $leftover',
      );

      expect(
        leftover / row.width,
        inInclusiveRange(0.12, 0.30),
        reason: 'the leftover is ${leftover / row.width} of the row',
      );
    });

    testWidgets('the leftover grows with the row but stays bounded', (
      tester,
    ) async {
      final narrow = await leftoverBetweenEnds(tester, const Size(320, 640));
      final phone = await leftoverBetweenEnds(tester, const Size(480, 800));
      final wide = await leftoverBetweenEnds(tester, const Size(1024, 768));

      expect(narrow, lessThan(phone));

      expect(
        wide,
        phone,
        reason:
            'the separation is a chasm on a wide window: $wide against '
            '$phone on a phone',
      );
      expect(
        tester.getRect(barRow()).width,
        lessThanOrEqualTo(SynapseGlass.barWidth),
      );

      expect(narrow, greaterThan(0));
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
