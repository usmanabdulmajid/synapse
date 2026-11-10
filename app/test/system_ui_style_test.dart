library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:auto_route/auto_route.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/presentation/editor/note_color_picker.dart';
import 'package:synapse_app/presentation/editor/note_editing_toolbar.dart';
import 'package:synapse_app/presentation/editor/note_editor_screen.dart';
import 'package:synapse_app/presentation/notebook/note_tag_picker.dart';

import 'note_editor_keyboard_inset_test.dart' show usePhoneScreen;
import 'note_editor_toolbar_test.dart' show focusAndRaiseKeyboard;
import 'notes_flow_test.dart' show closeEditor, repositoryFor, seedNote;
import 'support/test_harness.dart';

Future<void> _seedPaper(
  AppDatabase database, {
  required String id,
  required String paper,
}) => repositoryFor(database).saveNote(
  Note(
    id: id,
    title: 'Probe note',
    body: 'A short note.',
    updatedAt: DateTime(2026, 10, 3),
    createdAt: DateTime(2026, 10, 3),
    paper: paper,
  ),
);

Future<void> _openNote(
  WidgetTester tester,
  AppDatabase database, {
  String id = 'probe',
  String paper = 'pink',
}) async {
  await _seedPaper(database, id: id, paper: paper);
  await pumpApp(tester, database, initialLocation: '/notes/$id');
  await tester.pumpAndSettle();
}

SystemUiOverlayStyle _sent() => SystemChrome.latestStyle!;

Future<void> _openTagSheet(WidgetTester tester, String noteId) async {
  final context = tester.element(find.byType(NoteEditorScreen));
  unawaited(showNoteTagPicker(context, noteId));
  await tester.pumpAndSettle();
}

Future<void> _choosePaper(WidgetTester tester, SynapsePaperTone tone) async {
  await focusAndRaiseKeyboard(tester);
  final key = find.byKey(notePaperKey);
  await tester.ensureVisible(key);
  await tester.pumpAndSettle();
  await tester.tap(key);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(noteColorSwatchKey(tone)));
  await tester.pumpAndSettle();
}

Color _sheetSurface(Brightness brightness) {
  final scheme = brightness == Brightness.dark
      ? SynapseTheme.dark.colorScheme
      : SynapseTheme.light.colorScheme;
  return scheme.surfaceContainerLow;
}

void main() {
  testWidgets('leaving a note gives the navigation bar back to the theme', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await _openNote(tester, database);

    expect(
      _sent().systemNavigationBarColor,
      SynapsePaperTone.pink.paper,
      reason: 'the editor did not put the note paper on the navigation bar',
    );

    await closeEditor(tester);

    expect(find.byType(NoteEditorScreen), findsNothing);

    expect(
      _sent().systemNavigationBarColor,
      SynapseTheme.light.colorScheme.surface,
      reason: 'the notes list inherited the note paper on the navigation bar',
    );
    expect(_sent().systemNavigationBarIconBrightness, Brightness.dark);
  });

  testWidgets('the notes list is styled before any note was ever opened', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(
      database,
      id: 'probe',
      title: 'Probe note',
      body: 'A short note.',
    );

    await pumpApp(tester, database, initialLocation: '/notes');
    await tester.pumpAndSettle();

    expect(
      _sent().systemNavigationBarColor,
      SynapseTheme.light.colorScheme.surface,
    );
  });

  testWidgets('the tag sheet owns the theme surface while it is shown', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await _openNote(tester, database);

    await _openTagSheet(tester, 'probe');
    expect(find.byType(NoteTagPickerSheet), findsOneWidget);

    expect(_sent().systemNavigationBarColor, _sheetSurface(Brightness.light));
    expect(_sent().statusBarColor, _sheetSurface(Brightness.light));
    expect(_sent().systemNavigationBarIconBrightness, Brightness.dark);

    await tester.tap(find.byTooltip('Close the tag picker'));
    await tester.pumpAndSettle();
    expect(find.byType(NoteTagPickerSheet), findsNothing);

    expect(_sent().systemNavigationBarColor, SynapsePaperTone.pink.paper);
    expect(_sent().statusBarColor, SynapsePaperTone.pink.paper);
  });

  testWidgets('every supported sheet dismissal restores the note paper', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await _openNote(tester, database);

    Future<void> expectDismissed() async {
      expect(find.byType(NoteTagPickerSheet), findsNothing);
      expect(_sent().systemNavigationBarColor, SynapsePaperTone.pink.paper);
      expect(_sent().statusBarColor, SynapsePaperTone.pink.paper);
    }

    await _openTagSheet(tester, 'probe');
    await tester.tap(find.byTooltip('Close the tag picker'));
    await tester.pumpAndSettle();
    await expectDismissed();

    await _openTagSheet(tester, 'probe');
    await tester.tapAt(const Offset(8, 100));
    await tester.pumpAndSettle();
    await expectDismissed();

    await _openTagSheet(tester, 'probe');
    await tester.drag(find.byType(BottomSheet), const Offset(0, 500));
    await tester.pumpAndSettle();
    await expectDismissed();

    await _openTagSheet(tester, 'probe');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await expectDismissed();

    for (var i = 0; i < 3; i++) {
      await _openTagSheet(tester, 'probe');
      await tester.tap(find.byTooltip('Close the tag picker'));
      await tester.pumpAndSettle();
      await expectDismissed();
    }
  });

  testWidgets('a paper choice reaches the status and navigation bars', (
    tester,
  ) async {
    usePhoneScreen(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    await _openNote(tester, database, paper: 'neutral');
    expect(_sent().systemNavigationBarColor, SynapsePaperTone.neutral.paper);

    await _choosePaper(tester, SynapsePaperTone.pink);

    await tester.pump(const Duration(milliseconds: 700));

    expect(_sent().statusBarColor, SynapsePaperTone.pink.paper);
    expect(_sent().systemNavigationBarColor, SynapsePaperTone.pink.paper);
  });

  testWidgets('moving between notes moves both system bars', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await _seedPaper(database, id: 'pink', paper: 'pink');
    await _seedPaper(database, id: 'blue', paper: 'blue');

    await pumpApp(tester, database, initialLocation: '/notes/pink');
    await tester.pumpAndSettle();
    expect(_sent().systemNavigationBarColor, SynapsePaperTone.pink.paper);

    AutoRouter.of(tester.element(find.byType(NoteEditorScreen)))
        .navigatePath('/notes/blue');
    await tester.pumpAndSettle();

    expect(_sent().statusBarColor, SynapsePaperTone.blue.paper);
    expect(_sent().systemNavigationBarColor, SynapsePaperTone.blue.paper);
  });

  testWidgets('a live theme change reaches the destination it restores', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await _openNote(tester, database);

    expect(_sent().systemNavigationBarColor, SynapsePaperTone.pink.paper);
    expect(_sent().systemNavigationBarIconBrightness, Brightness.dark);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpAndSettle();
    expect(_sent().systemNavigationBarColor, SynapsePaperTone.pink.paper);

    await closeEditor(tester);

    expect(
      _sent().systemNavigationBarColor,
      SynapseTheme.dark.colorScheme.surface,
      reason: 'the dark destination was restored with a light theme style',
    );
    expect(_sent().systemNavigationBarIconBrightness, Brightness.light);
  });

  testWidgets('a new note starts on the neutral paper style', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(
      tester,
      database,
      initialLocation: '/notes/new',
      settle: false,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    expect(find.byType(NoteEditorScreen), findsOneWidget);
    expect(_sent().statusBarColor, SynapsePaperTone.neutral.paper);
    expect(_sent().systemNavigationBarColor, SynapsePaperTone.neutral.paper);
  });

  testWidgets('a platform back press leaves the destination style too', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await _openNote(tester, database);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(NoteEditorScreen), findsNothing);
    expect(
      _sent().systemNavigationBarColor,
      SynapseTheme.light.colorScheme.surface,
    );
  });

  testWidgets('iOS takes the sheet and editor status-bar styles', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final database = createTestDatabase();
    addTearDown(database.close);
    await _openNote(tester, database);

    expect(_sent().statusBarColor, SynapsePaperTone.pink.paper);

    await _openTagSheet(tester, 'probe');
    expect(_sent().statusBarColor, _sheetSurface(Brightness.light));

    await tester.tap(find.byTooltip('Close the tag picker'));
    await tester.pumpAndSettle();
    expect(_sent().statusBarColor, SynapsePaperTone.pink.paper);

    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('the sheet follows the dark theme while it is shown', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final database = createTestDatabase();
    addTearDown(database.close);
    await _openNote(tester, database);

    await _openTagSheet(tester, 'probe');

    expect(_sent().systemNavigationBarColor, _sheetSurface(Brightness.dark));
    expect(_sent().systemNavigationBarIconBrightness, Brightness.light);
    expect(_sent().statusBarIconBrightness, Brightness.light);
  });

  group('style selection', () {
    test('a pale surface takes dark icons on both bars', () {
      final style = systemUiStyleForSurface(SynapsePaperTone.yellow.paper);

      expect(style.statusBarColor, SynapsePaperTone.yellow.paper);
      expect(style.systemNavigationBarColor, SynapsePaperTone.yellow.paper);
      expect(style.statusBarIconBrightness, Brightness.dark);
      expect(style.statusBarBrightness, Brightness.light);
      expect(style.systemNavigationBarIconBrightness, Brightness.dark);
    });

    test('a dark surface takes light icons on both bars', () {
      final style = systemUiStyleForSurface(const Color(0xFF101010));

      expect(style.statusBarColor, const Color(0xFF101010));
      expect(style.systemNavigationBarColor, const Color(0xFF101010));
      expect(style.statusBarIconBrightness, Brightness.light);

      expect(style.statusBarBrightness, Brightness.dark);
      expect(style.systemNavigationBarIconBrightness, Brightness.light);
    });

    testWidgets('a themed modal surface is what the sheet style follows', (
      tester,
    ) async {
      const themedSurface = Color(0xFF102030);
      late SystemUiOverlayStyle selected;
      await tester.pumpWidget(
        MaterialApp(
          theme: SynapseTheme.light.copyWith(
            bottomSheetTheme: const BottomSheetThemeData(
              modalBackgroundColor: themedSurface,
            ),
          ),
          home: Builder(
            builder: (context) {
              selected = modalSheetSystemUiStyle(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(selected.statusBarColor, themedSurface);
      expect(selected.systemNavigationBarColor, themedSurface);
      expect(selected.systemNavigationBarIconBrightness, Brightness.light);
    });
  });

  testWidgets('a stale style does not come back after the editor is gone', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await _openNote(tester, database);

    await closeEditor(tester);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(
      _sent().systemNavigationBarColor,
      SynapseTheme.light.colorScheme.surface,
    );
    expect(
      _sent().systemNavigationBarColor,
      isNot(SynapsePaperTone.pink.paper),
    );
  });
}
