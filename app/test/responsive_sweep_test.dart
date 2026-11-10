library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

import 'note_editor_toolbar_test.dart' show focusAndRaiseKeyboard, toolbar;
import 'notes_flow_test.dart' show seedNote;
import 'support/nav_bar.dart' show tapTab;
import 'support/test_harness.dart';

const List<({String name, Size size})> sweep = [
  (name: '320 phone', size: Size(320, 568)),
  (name: '390 phone', size: Size(390, 844)),
  (name: '600 tablet portrait', size: Size(600, 960)),
  (name: '840 tablet portrait', size: Size(840, 1180)),
  (name: '1280 desktop', size: Size(1280, 800)),

  (name: '844 phone landscape', size: Size(844, 390)),
];

void useScreen(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

void main() {
  group('the keyboard does not swallow the chrome', () {
    for (final entry in [
      (name: '320 phone', size: Size(320, 568), keyboard: 300.0),

      (name: '844 phone landscape', size: Size(844, 390), keyboard: 160.0),
    ]) {
      testWidgets(
        '${entry.name}: the toolbar and the way back stay on screen',
        (tester) async {
          useScreen(tester, entry.size);
          final database = createTestDatabase();
          addTearDown(database.close);
          await seedNote(
            database,
            id: 'note',
            title: 'A note',
            body: 'Body text.',
          );

          await pumpApp(tester, database, initialLocation: '/notes/note');
          await focusAndRaiseKeyboard(tester);

          tester.view.viewInsets = FakeViewPadding(bottom: entry.keyboard);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final keyboardTop = entry.size.height - entry.keyboard;
          for (final finder in [toolbar(), find.byTooltip('Close note')]) {
            expect(finder, findsOneWidget, reason: '${entry.name}: missing');
            final rect = tester.getRect(finder);
            expect(
              rect.bottom,
              lessThanOrEqualTo(keyboardTop),
              reason: '${entry.name}: the chrome is under the keyboard',
            );
          }
        },
      );
    }
  });

  group('a notch and a gesture bar', () {
    testWidgets('do not clip the bar or the list', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      tester.view.padding = const FakeViewPadding(
        top: 47,
        left: 24,
        bottom: 34,
      );
      addTearDown(tester.view.reset);

      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'note', title: 'A note', body: 'Body.');
      await pumpApp(tester, database);
      expect(tester.takeException(), isNull);

      final item = tester.getRect(
        find
            .descendant(
              of: find.byType(GlassNavBar),
              matching: find.text('Notes'),
            )
            .first,
      );
      expect(
        item.bottom,
        lessThanOrEqualTo(844 - 34),
        reason: 'the bar content runs into the gesture area',
      );
      expect(
        item.top,
        greaterThanOrEqualTo(47),
        reason: 'the bar is under the notch',
      );
    });
  });

  for (final entry in sweep) {
    group(entry.name, () {
      testWidgets('every destination is reachable and nothing overflows', (
        tester,
      ) async {
        useScreen(tester, entry.size);
        final database = createTestDatabase();
        addTearDown(database.close);
        await seedNote(
          database,
          id: 'note',
          title: 'A note',
          body: 'Body text that is short.',
        );

        await pumpApp(tester, database);
        expect(tester.takeException(), isNull);

        for (final tab in ['Notes', 'Ask', 'Settings']) {
          await tapTab(tester, tab);
          expect(
            find.text(tab),
            findsWidgets,
            reason: '$tab is not on screen at ${entry.name}',
          );
          expect(tester.takeException(), isNull);
        }
      });

      testWidgets('the last note can be brought into view', (tester) async {
        useScreen(tester, entry.size);
        final database = createTestDatabase();
        addTearDown(database.close);

        for (var i = 0; i < 12; i++) {
          await seedNote(
            database,
            id: 'n$i',
            title: 'Note $i',
            body: 'Body $i with a sentence to give the card height.',
          );
        }

        await pumpApp(tester, database);

        final last = find.text('Note 11');
        await tester.scrollUntilVisible(
          last,
          300,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
          maxScrolls: 60,
        );
        await tester.pumpAndSettle();

        final rect = tester.getRect(last);
        final screenHeight = entry.size.height;
        expect(
          rect.bottom,
          lessThan(screenHeight),
          reason: 'the last note is below the screen at ${entry.name}',
        );

        final bar = find.byType(GlassNavBar).first;
        expect(
          rect.bottom,
          lessThanOrEqualTo(tester.getRect(bar).top),
          reason: 'the last note sits under the floating bar at ${entry.name}',
        );
        expect(tester.takeException(), isNull);
      });
    });
  }
}
