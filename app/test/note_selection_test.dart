library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/presentation/editor/note_editor_screen.dart';

import 'notes_card_actions_test.dart' show RecordingNoteSharer, dragCardOnto;
import 'notes_flow_test.dart' show repositoryFor, seedNote;
import 'notes_search_test.dart' show openSearch, resultCards, type;
import 'support/nav_bar.dart' show locationOf;
import 'support/test_harness.dart';

Future<void> seedAt(AppDatabase database, String id, String title, int day) {
  final at = DateTime(2026, 10, day);
  return repositoryFor(database).saveNote(
    Note(
      id: id,
      title: title,
      body: 'The body of $title mentions a spare key.',
      updatedAt: at,
      createdAt: at,
    ),
  );
}

void useTallPhone(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(400, 1400);
  addTearDown(tester.view.reset);
}

Finder cardTitled(String title) => find.widgetWithText(NoteCard, title);

Future<void> longPressCard(WidgetTester tester, String title) async {
  await tester.longPress(cardTitled(title));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> tapCard(WidgetTester tester, String title) async {
  await tester.tap(cardTitled(title));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

List<NoteSelectionIndicator> indicators(WidgetTester tester) => tester
    .widgetList<NoteSelectionIndicator>(find.byType(NoteSelectionIndicator))
    .toList();

Future<void> cancelSelection(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> openBulkDelete(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Delete selected notes'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Finder dialogText(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

void main() {
  testWidgets('entering and leaving selection keeps the cards alive', (
    tester,
  ) async {
    useTallPhone(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedAt(database, 'alpha', 'Alpha', 2);
    await seedAt(database, 'bravo', 'Bravo', 1);

    await pumpApp(tester, database);
    final alpha = find.widgetWithText(NoteCard, 'Alpha');
    final bravo = find.widgetWithText(NoteCard, 'Bravo');
    final alphaBefore = tester.state(alpha);
    final bravoBefore = tester.state(bravo);

    await longPressCard(tester, 'Alpha');

    expect(identical(tester.state(alpha), alphaBefore), isTrue);
    expect(identical(tester.state(bravo), bravoBefore), isTrue);

    await tapCard(tester, 'Alpha');
    expect(find.widgetWithText(AppBar, 'Notes'), findsOneWidget);
    expect(identical(tester.state(alpha), alphaBefore), isTrue);
    expect(identical(tester.state(bravo), bravoBefore), isTrue);
  });

  testWidgets('a long press on the folded corner never selects', (
    tester,
  ) async {
    useTallPhone(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedAt(database, 'alpha', 'Alpha', 2);
    await seedAt(database, 'bravo', 'Bravo', 1);

    await pumpApp(tester, database);
    final sheet = tester.getRect(
      find.descendant(
        of: cardTitled('Alpha'),
        matching: find.byKey(noteCardGestureKey),
      ),
    );
    final gesture = await tester.startGesture(
      sheet.topLeft + SynapsePaper.restingCorner(sheet.size),
    );
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('1 selected'), findsNothing);
    expect(find.byType(NoteSelectionIndicator), findsNothing);

    await gesture.up();
    await tester.pump();
    expect(find.widgetWithText(AppBar, 'Notes'), findsOneWidget);
  });

  testWidgets('a peel after the selection deadline still acts on one note', (
    tester,
  ) async {
    useTallPhone(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedAt(database, 'alpha', 'Alpha', 2);
    final sharer = RecordingNoteSharer();

    await pumpApp(tester, database, noteSharer: sharer);
    await dragCardOnto(tester, cardTitled('Alpha'), NoteCardAction.share);

    expect(sharer.calls, hasLength(1));
    expect(find.widgetWithText(AppBar, 'Notes'), findsOneWidget);
    expect(find.byType(NoteSelectionIndicator), findsNothing);
  });

  testWidgets(
    'selection activates at the long-press deadline, not on release',
    (tester) async {
      useTallPhone(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedAt(database, 'alpha', 'Alpha', 2);
      await seedAt(database, 'bravo', 'Bravo', 1);

      await pumpApp(tester, database);
      final gesture = await tester.startGesture(
        tester.getCenter(cardTitled('Alpha')),
      );

      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('1 selected'), findsOneWidget);
      expect(find.byType(NoteSelectionIndicator), findsNWidgets(2));

      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('1 selected'), findsOneWidget);
      expect(find.byType(NoteSelectionIndicator), findsNWidgets(2));
    },
  );

  testWidgets('long press enters selection, selects one and gives one haptic', (
    tester,
  ) async {
    useTallPhone(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedAt(database, 'alpha', 'Alpha', 2);
    await seedAt(database, 'bravo', 'Bravo', 1);

    var haptics = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') haptics++;
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await pumpApp(tester, database);
    final cardBefore = tester.getRect(cardTitled('Alpha'));

    await longPressCard(tester, 'Alpha');

    expect(haptics, 1);
    expect(find.text('1 selected'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Cancel'), findsOneWidget);
    expect(find.byTooltip('Delete selected notes'), findsOneWidget);

    expect(find.text('Delete this note?'), findsNothing);

    final drawn = indicators(tester);
    expect(drawn, hasLength(2));
    expect(drawn.where((indicator) => indicator.selected), hasLength(1));
    expect(
      drawn.first.selected,
      isTrue,
      reason: 'the long-pressed note must be selected, not merely armed',
    );

    expect(find.byType(NoteSelectionIndicator), findsNWidgets(2));
    expect(tester.getRect(cardTitled('Alpha')), cardBefore);
    final indicator = tester.getRect(find.byType(NoteSelectionIndicator).first);
    expect(
      indicator.left,
      greaterThanOrEqualTo(cardBefore.left),
      reason: 'the indicator escaped the card on the left',
    );
    expect(
      indicator.top,
      greaterThanOrEqualTo(cardBefore.top),
      reason: 'the indicator escaped the card at the top',
    );

    expect(find.byIcon(LucideIcons.check), findsOneWidget);

    await tapCard(tester, 'Bravo');
    expect(find.text('2 selected'), findsOneWidget);
    expect(haptics, 1);
    expect(indicators(tester).where((i) => i.selected), hasLength(2));

    await tapCard(tester, 'Alpha');
    expect(find.text('1 selected'), findsOneWidget);
    await tapCard(tester, 'Bravo');
    expect(find.widgetWithText(AppBar, 'Notes'), findsOneWidget);
    expect(find.byType(NoteSelectionIndicator), findsNothing);
    expect(find.byTooltip('Delete selected notes'), findsNothing);
  });

  testWidgets('Cancel clears the selection without deleting anything', (
    tester,
  ) async {
    useTallPhone(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedAt(database, 'alpha', 'Alpha', 2);
    await seedAt(database, 'bravo', 'Bravo', 1);

    await pumpApp(tester, database);
    await longPressCard(tester, 'Alpha');
    await tapCard(tester, 'Bravo');
    expect(find.text('2 selected'), findsOneWidget);

    await cancelSelection(tester);

    expect(find.widgetWithText(AppBar, 'Notes'), findsOneWidget);
    expect(find.byType(NoteSelectionIndicator), findsNothing);
    expect(cardTitled('Alpha'), findsOneWidget);
    expect(cardTitled('Bravo'), findsOneWidget);
    expect((await repositoryFor(database).getNote('alpha')).isOk, isTrue);
    expect((await repositoryFor(database).getNote('bravo')).isOk, isTrue);
  });

  testWidgets('bulk Delete asks first, keeps the selection on cancel, and '
      'removes the notes on confirm', (tester) async {
    useTallPhone(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedAt(database, 'alpha', 'Alpha', 2);
    await seedAt(database, 'bravo', 'Bravo', 1);
    await seedAt(database, 'charlie', 'Charlie', 3);

    await pumpApp(tester, database);
    await longPressCard(tester, 'Alpha');
    await tapCard(tester, 'Bravo');
    expect(find.text('2 selected'), findsOneWidget);

    await openBulkDelete(tester);
    expect(find.text('Delete 2 notes?'), findsOneWidget);
    expect(
      find.textContaining('2 notes and their index entries'),
      findsOneWidget,
    );
    await tester.tap(dialogText('Cancel'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('2 selected'), findsOneWidget);
    expect(find.byType(NoteSelectionIndicator), findsNWidgets(3));

    await openBulkDelete(tester);
    await tester.tap(dialogText('Delete'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.widgetWithText(AppBar, 'Notes'), findsOneWidget);
    expect(find.byType(NoteSelectionIndicator), findsNothing);
    expect(cardTitled('Alpha'), findsNothing);
    expect(cardTitled('Bravo'), findsNothing);
    expect(cardTitled('Charlie'), findsOneWidget);
    expect((await repositoryFor(database).getNote('alpha')).isErr, isTrue);
    expect((await repositoryFor(database).getNote('bravo')).isErr, isTrue);
    expect((await repositoryFor(database).getNote('charlie')).isOk, isTrue);
  });

  testWidgets('the first system back leaves selection mode and stays put', (
    tester,
  ) async {
    useTallPhone(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedAt(database, 'alpha', 'Alpha', 1);

    var leftTheApp = false;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') leftTheApp = true;
        return null;
      },
    );

    await pumpApp(tester, database);
    await longPressCard(tester, 'Alpha');
    expect(find.text('1 selected'), findsOneWidget);

    final handled = await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(handled, isTrue);
    expect(leftTheApp, isFalse);
    expect(locationOf(tester), '/notes');
    expect(find.widgetWithText(AppBar, 'Notes'), findsOneWidget);
    expect(find.byType(NoteSelectionIndicator), findsNothing);
    expect(cardTitled('Alpha'), findsOneWidget);
    expect((await repositoryFor(database).getNote('alpha')).isOk, isTrue);
  });

  testWidgets('a normal tap opens the note when selection is not active', (
    tester,
  ) async {
    useTallPhone(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedAt(database, 'alpha', 'Alpha', 1);

    await pumpApp(tester, database);
    await tester.tap(cardTitled('Alpha'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(NoteEditorScreen), findsOneWidget);
    expect(locationOf(tester), '/notes/alpha');
  });

  testWidgets('selection works on search results and preserves the query', (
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
    await seedNote(
      database,
      id: 'other',
      title: 'Another note',
      body: 'The shed key is in the tin beside the flowerpot.',
    );

    await pumpApp(tester, database);
    await openSearch(tester);
    await type(tester, 'flowerpot');
    expect(resultCards(), findsNWidgets(2));

    await tester.longPress(resultCards().first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('1 selected'), findsOneWidget);
    expect(find.byType(NoteSelectionIndicator), findsNWidgets(2));
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      'flowerpot',
    );

    await cancelSelection(tester);

    expect(find.widgetWithText(AppBar, 'Notes'), findsOneWidget);
    expect(find.byType(NoteSelectionIndicator), findsNothing);
    expect(resultCards(), findsNWidgets(2));
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      'flowerpot',
    );
  });

  testWidgets('a query change drops selected notes that left the results', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(
      database,
      id: 'probe',
      title: 'Probe note',
      body: 'The spare key is under the third flowerpot by the front door.',
    );
    await seedNote(
      database,
      id: 'other',
      title: 'Another note',
      body: 'The shed key is in the tin beside the flowerpot.',
    );

    await pumpApp(tester, database);
    await openSearch(tester);
    await type(tester, 'flowerpot');
    expect(resultCards(), findsNWidgets(2));

    final selectedTitle = tester.widget<NoteCard>(resultCards().first).title;
    await tester.longPress(resultCards().first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('1 selected'), findsOneWidget);

    await type(tester, selectedTitle == 'Probe note' ? 'shed' : 'front door');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(resultCards(), findsOneWidget);
    expect(find.byType(NoteSelectionIndicator), findsNothing);
    expect(find.widgetWithText(AppBar, 'Notes'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      selectedTitle == 'Probe note' ? 'shed' : 'front door',
    );
  });

  group('the indicator is the reference two-state disc', () {
    Future<void> pumpIndicator(
      WidgetTester tester, {
      required bool selected,
      required ThemeData theme,
    }) async {
      final ink = SynapsePaperTone.neutral.ink;
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Center(
              child: NoteSelectionIndicator(
                selected: selected,
                ink: ink,
                onTap: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    List<Container> discs(WidgetTester tester) => tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(NoteSelectionIndicator),
            matching: find.byType(Container),
          ),
        )
        .toList();

    testWidgets('selected: a surface disc, a thin ink outline and a check', (
      tester,
    ) async {
      final colors = SynapseColors.dark();
      await pumpIndicator(tester, selected: true, theme: SynapseTheme.dark);

      final all = discs(tester);
      expect(all, hasLength(1));
      final decoration = all.single.decoration! as BoxDecoration;
      expect(decoration.shape, BoxShape.circle);
      expect(decoration.color, colors.surface);
      expect((decoration.border! as Border).top.color, colors.onSurface);
      expect(
        (decoration.border! as Border).top.width,
        SynapseSizing.selectionIndicatorRing,
      );
      expect(
        tester.widget<Icon>(find.byIcon(LucideIcons.check)).color,
        colors.onSurface,
      );
      expect(
        tester.getSize(find.byType(NoteSelectionIndicator)),
        const Size(noteSelectionIndicatorTarget, noteSelectionIndicatorTarget),
      );
      expect(
        tester
            .widget<AnimatedSwitcher>(
              find.descendant(
                of: find.byType(NoteSelectionIndicator),
                matching: find.byType(AnimatedSwitcher),
              ),
            )
            .duration,
        SynapseMotion.selection,
      );
    });

    testWidgets('unselected uses the paper ink, not the dark theme variant', (
      tester,
    ) async {
      final ink = SynapsePaperTone.neutral.ink;
      await pumpIndicator(tester, selected: false, theme: SynapseTheme.dark);

      final all = discs(tester);
      expect(all, hasLength(2), reason: 'the outer ring and the inner disc');
      final outer = all.first.decoration! as BoxDecoration;
      final inner = all.last.decoration! as BoxDecoration;
      expect(outer.shape, BoxShape.circle);
      expect(inner.shape, BoxShape.circle);
      expect(
        (outer.border! as Border).top.color,
        ink.withValues(alpha: SynapseStateLayers.selectionRing),
      );
      expect(
        (inner.border! as Border).top.color,
        ink.withValues(alpha: SynapseStateLayers.selectionInnerRing),
      );
      expect(
        inner.color,
        ink.withValues(alpha: SynapseStateLayers.selectionFill),
      );
      expect(find.byIcon(LucideIcons.check), findsNothing);
    });
  });
}
