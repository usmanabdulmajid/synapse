library;

import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:auto_route/auto_route.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/indexer.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/repositories.dart';
import 'package:synapse_app/presentation/editor/note_color_picker.dart';
import 'package:synapse_app/presentation/editor/note_editor_screen.dart';
import 'package:synapse_app/presentation/editor/note_editing_toolbar.dart';
import 'package:synapse_app/presentation/notebook/indexing_providers.dart';

import 'note_editor_keyboard_inset_test.dart' show setKeyboard, usePhoneScreen;
import 'note_editor_toolbar_test.dart' show focusAndRaiseKeyboard, toolbar;
import 'note_markdown_test.dart' show tapRead;
import 'notes_flow_test.dart'
    show
        cardTitled,
        closeEditor,
        editorTitleField,
        repositoryFor,
        seedNote,
        settleSave;
import 'support/note_body.dart';
import 'support/test_harness.dart';
import 'support/strings.dart';

Future<void> _seedPaperNote(
  AppDatabase database, {
  required String id,
  required String title,
  required String body,
  String? paper,
}) async {
  await repositoryFor(database).saveNote(
    Note(
      id: id,
      title: title,
      body: body,
      updatedAt: DateTime(2026, 10, 3),
      createdAt: DateTime(2026, 10, 3),
      paper: paper,
    ),
  );
}

Future<Note> _stored(AppDatabase database, String id) async =>
    (await repositoryFor(database).getNote(id)).valueOrNull!;

Future<NoteRow> _row(AppDatabase database, String id) => (database.select(
  database.notes,
)..where((row) => row.id.equals(id))).getSingle();

Finder _dialog() => find.byKey(noteColorPickerDialog);

Finder _swatch(SynapsePaperTone tone) => find.byKey(noteColorSwatchKey(tone));

Finder _checkIn(Finder scope) =>
    find.descendant(of: scope, matching: find.byIcon(LucideIcons.check));

Future<void> _openPicker(WidgetTester tester) async {
  final key = find.byKey(notePaperKey);
  expect(key, findsOneWidget, reason: 'the toolbar has no paper key');
  await tester.ensureVisible(key);
  await tester.pumpAndSettle();
  await tester.tap(key);
  await tester.pumpAndSettle();
  expect(_dialog(), findsOneWidget);
}

Future<void> _openWithKeyboard(
  WidgetTester tester,
  AppDatabase database, {
  String id = 'probe',
}) async {
  usePhoneScreen(tester);
  await pumpApp(tester, database, initialLocation: '/notes/$id');
  await focusAndRaiseKeyboard(tester);
  expect(toolbar(), findsOneWidget);
}

Future<void> _openFromList(WidgetTester tester, String title) async {
  final card = find.ancestor(
    of: find.text(title),
    matching: find.byType(NoteCard),
  );

  await tester.ensureVisible(card);
  await tester.pumpAndSettle();
  await tester.tap(card);

  await tester.pumpAndSettle();
}

Future<void> _focusBody(WidgetTester tester) async {
  richBodyEditor(tester)!.focusNode.requestFocus();
  await tester.pump();
  expect(toolbar(), findsOneWidget);
}

Scaffold _editorScaffold(WidgetTester tester) => tester.widget<Scaffold>(
  find.descendant(
    of: find.byType(NoteEditorScreen),
    matching: find.byType(Scaffold),
  ),
);

AppBar _editorAppBar(WidgetTester tester) => tester.widget<AppBar>(
  find.descendant(
    of: find.byType(NoteEditorScreen),
    matching: find.byType(AppBar),
  ),
);

void _expectPaper(
  WidgetTester tester,
  SynapsePaperTone tone, {
  bool body = true,
}) {
  expect(
    _editorScaffold(tester).backgroundColor,
    tone.paper,
    reason: 'the editor scaffold is not the note paper',
  );
  expect(
    _editorAppBar(tester).backgroundColor,
    tone.paper,
    reason: 'the editor app bar is not the note paper',
  );
  if (!body) return;
  final boxes = tester.widgetList<ColoredBox>(
    find.descendant(
      of: find.byType(NoteEditorScreen),
      matching: find.byType(ColoredBox),
    ),
  );
  expect(
    boxes.where((box) => box.color == tone.paper),
    isNotEmpty,
    reason: 'the editor body paints no surface in the note paper',
  );
}

class _RecordingIndexer extends BackgroundIndexer {
  _RecordingIndexer(NoteRepository repository)
    : super(
        NoteIndexer(
          repository: repository,
          embedder: LocalHashEmbeddingProvider(),
        ),
      );

  int requests = 0;

  @override
  Future<void> request() {
    requests++;
    return Future<void>.value();
  }
}

void main() {
  group('the dialogue', () {
    testWidgets('has twelve swatches, no text, no button and one selection', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'A short note.',
      );
      await _openWithKeyboard(tester, database);
      await _openPicker(tester);

      expect(SynapsePaperPalette.tones, hasLength(12));
      for (final tone in SynapsePaperPalette.tones) {
        expect(_swatch(tone), findsOneWidget, reason: 'no ${tone.id} swatch');
      }
      expect(
        find
            .descendant(of: _dialog(), matching: find.byType(Semantics))
            .evaluate()
            .length,
        greaterThanOrEqualTo(12),
      );

      expect(
        find.descendant(of: _dialog(), matching: find.byType(Text)),
        findsNothing,
        reason: 'the picker draws text, and it must draw none',
      );
      expect(
        find.descendant(of: _dialog(), matching: find.byType(IconButton)),
        findsNothing,
        reason: 'the picker has a button; a swatch is the whole interaction',
      );
      expect(
        find.descendant(of: _dialog(), matching: find.byType(TextButton)),
        findsNothing,
      );

      expect(
        _checkIn(_dialog()),
        findsOneWidget,
        reason: 'exactly one swatch carries the selected marker',
      );
      expect(_checkIn(_swatch(SynapsePaperTone.neutral)), findsOneWidget);
      for (final tone in SynapsePaperPalette.tones.where(
        (tone) => tone != SynapsePaperTone.neutral,
      )) {
        expect(
          _checkIn(_swatch(tone)),
          findsNothing,
          reason: '${tone.id} was marked although it is not the note\'s paper',
        );
      }

      for (final tone in SynapsePaperPalette.tones) {
        final data = tester.getSemantics(_swatch(tone)).getSemanticsData();
        expect(data.label, noteColorLabel(englishStrings, tone));
        expect(
          data.flagsCollection.isSelected,
          tone == SynapsePaperTone.neutral ? Tristate.isTrue : Tristate.isFalse,
          reason: '${tone.id} announces the wrong selected state',
        );
        expect(
          data.hasAction(SemanticsAction.tap),
          isTrue,
          reason: '${tone.id} cannot be operated by a reader who cannot see it',
        );
      }
      handle.dispose();
    });

    testWidgets('dismissing it changes nothing and writes nothing', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await _seedPaperNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'A short note.',
        paper: 'pink',
      );
      await _openWithKeyboard(tester, database);
      final before = await _stored(database, 'probe');

      await _openPicker(tester);

      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();

      expect(_dialog(), findsNothing);
      await settleSave(tester);
      final after = await _stored(database, 'probe');
      expect(after.paper, before.paper);
      expect(after.updatedAt, before.updatedAt);
      expect(toolbar(), findsOneWidget, reason: 'the bar must come back');
    });

    testWidgets('a stored id this build does not know is marked as neutral', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await _seedPaperNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'A short note.',
        paper: 'chartreuse',
      );
      await _openWithKeyboard(tester, database);
      await _openPicker(tester);

      expect(_checkIn(_swatch(SynapsePaperTone.neutral)), findsOneWidget);
      for (final tone in SynapsePaperPalette.tones.where(
        (tone) => tone != SynapsePaperTone.neutral,
      )) {
        expect(_checkIn(_swatch(tone)), findsNothing);
      }

      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      await settleSave(tester);
      expect((await _stored(database, 'probe')).paper, 'chartreuse');
    });
  });

  group('choosing a paper', () {
    testWidgets('applies it at once, closes, and reopens on that swatch', (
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
      await _openWithKeyboard(tester, database);
      await _openPicker(tester);

      await tester.tap(_swatch(SynapsePaperTone.yellow));
      await tester.pumpAndSettle();

      expect(_dialog(), findsNothing);

      await _openPicker(tester);
      expect(_checkIn(_swatch(SynapsePaperTone.yellow)), findsOneWidget);
      expect(_checkIn(_swatch(SynapsePaperTone.neutral)), findsNothing);
      final selected = tester
          .getSemantics(_swatch(SynapsePaperTone.yellow))
          .getSemanticsData();
      expect(selected.flagsCollection.isSelected, Tristate.isTrue);
      expect(selected.label, 'Yellow paper');
    });

    testWidgets('a colour-only change is written, and re-indexing is still '
        'requested', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'A short note.',
      );
      final indexer = _RecordingIndexer(repositoryFor(database));
      usePhoneScreen(tester);
      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/probe',
        indexer: indexer,
      );
      await focusAndRaiseKeyboard(tester);

      final before = await _row(database, 'probe');
      await _openPicker(tester);
      await tester.tap(_swatch(SynapsePaperTone.yellow));
      await tester.pumpAndSettle();
      await settleSave(tester);

      final after = await _row(database, 'probe');
      expect(after.paper, 'yellow', reason: 'the note did not store its paper');

      expect(after.title, before.title);
      expect(after.body, before.body);
      expect(after.createdAt, before.createdAt);
      expect(after.revision, before.revision);
      expect(
        indexer.requests,
        greaterThanOrEqualTo(1),
        reason: 'a colour write skipped the background re-index',
      );
    });

    testWidgets('unsaved title and body survive the pick and are written with '
        'the colour', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'The stored body.',
      );
      await _openWithKeyboard(tester, database);

      await tester.enterText(editorTitleField(), 'A title typed just now');
      await typeBody(tester, 'A body typed just now.');
      await tester.pump(const Duration(milliseconds: 100));
      await _focusBody(tester);

      await _openPicker(tester);
      await tester.tap(_swatch(SynapsePaperTone.pink));
      await tester.pumpAndSettle();

      expect(
        tester.widget<TextField>(editorTitleField()).controller!.text,
        'A title typed just now',
      );
      expect(bodyText(tester), 'A body typed just now.');
      expect(_dialog(), findsNothing);

      await settleSave(tester);
      final stored = await _stored(database, 'probe');
      expect(stored.title, 'A title typed just now');
      expect(stored.body, 'A body typed just now.');
      expect(stored.paper, 'pink');
    });

    testWidgets('the list behind the editor is refreshed by the colour write', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Old title',
        body: 'The stored body.',
      );
      await _openWithKeyboard(tester, database);

      await tester.enterText(editorTitleField(), 'Renamed while choosing');
      await typeBody(tester, 'New body.');
      await tester.pump(const Duration(milliseconds: 100));
      await _focusBody(tester);
      await _openPicker(tester);
      await tester.tap(_swatch(SynapsePaperTone.sage));
      await tester.pumpAndSettle();
      await settleSave(tester);

      await closeEditor(tester);
      expect(cardTitled('Renamed while choosing'), findsOneWidget);
      expect(cardTitled('Old title'), findsNothing);
    });
  });

  group('two notes', () {
    testWidgets('keep independent papers across a reopen', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'yellow-note',
        title: 'Yellow note',
        body: 'One.',
      );
      await seedNote(
        database,
        id: 'pink-note',
        title: 'Pink note',
        body: 'Two.',
      );

      usePhoneScreen(tester);
      await pumpApp(tester, database);
      await _openFromList(tester, 'Yellow note');
      await focusAndRaiseKeyboard(tester);
      await _openPicker(tester);
      await tester.tap(_swatch(SynapsePaperTone.yellow));
      await tester.pumpAndSettle();
      await settleSave(tester);
      expect((await _stored(database, 'yellow-note')).paper, 'yellow');

      await closeEditor(tester);
      await _openFromList(tester, 'Pink note');
      await focusAndRaiseKeyboard(tester);
      await _openPicker(tester);
      await tester.tap(_swatch(SynapsePaperTone.pink));
      await tester.pumpAndSettle();
      await settleSave(tester);
      expect((await _stored(database, 'pink-note')).paper, 'pink');

      await closeEditor(tester);
      await _openFromList(tester, 'Yellow note');
      await focusAndRaiseKeyboard(tester);
      await _openPicker(tester);
      expect(_checkIn(_swatch(SynapsePaperTone.yellow)), findsOneWidget);
      expect(_checkIn(_swatch(SynapsePaperTone.pink)), findsNothing);
      expect((await _stored(database, 'yellow-note')).paper, 'yellow');
      expect((await _stored(database, 'pink-note')).paper, 'pink');
    });
  });

  group('the editor wears the note paper', () {
    testWidgets('a new note opens on the default paper before it is saved', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/new',
        settle: false,
      );

      await tester.pump();
      expect(find.byType(NoteEditorScreen), findsOneWidget);

      _expectPaper(tester, SynapsePaperTone.fallback, body: false);

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      _expectPaper(tester, SynapsePaperTone.fallback);

      final notes = (await repositoryFor(database).listNotes()).valueOrNull!;
      expect(notes, hasLength(1));
      expect(notes.single.paper, isNull);
    });

    for (final brightness in Brightness.values) {
      testWidgets(
        'an existing note opens on its stored paper in the ${brightness.name} '
        'theme',
        (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          final database = createTestDatabase();
          addTearDown(database.close);
          await _seedPaperNote(
            database,
            id: 'probe',
            title: 'Probe note',
            body: 'A short note.',
            paper: 'pink',
          );

          usePhoneScreen(tester);
          await pumpApp(tester, database, initialLocation: '/notes/probe');
          await tester.pumpAndSettle();

          _expectPaper(tester, SynapsePaperTone.pink);
        },
      );
    }

    testWidgets('a picker choice repaints the editor before the write lands', (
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
      await _openWithKeyboard(tester, database);
      _expectPaper(tester, SynapsePaperTone.neutral);

      await _openPicker(tester);
      await tester.tap(_swatch(SynapsePaperTone.yellow));
      await tester.pumpAndSettle();

      expect(_dialog(), findsNothing);
      _expectPaper(tester, SynapsePaperTone.yellow);

      await settleSave(tester);
      expect((await _stored(database, 'probe')).paper, 'yellow');
    });

    testWidgets('several choices leave the last one on screen and in storage', (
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
      await _openWithKeyboard(tester, database);

      for (final tone in [
        SynapsePaperTone.yellow,
        SynapsePaperTone.blue,
        SynapsePaperTone.sage,
      ]) {
        await _openPicker(tester);
        await tester.tap(_swatch(tone));
        await tester.pumpAndSettle();
        _expectPaper(tester, tone);
      }

      await settleSave(tester);
      expect((await _stored(database, 'probe')).paper, 'sage');
    });

    testWidgets('navigating between notes repaints for each note', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await _seedPaperNote(
        database,
        id: 'yellow-note',
        title: 'Yellow note',
        body: 'One.',
        paper: 'yellow',
      );
      await _seedPaperNote(
        database,
        id: 'pink-note',
        title: 'Pink note',
        body: 'Two.',
        paper: 'pink',
      );

      usePhoneScreen(tester);
      await pumpApp(tester, database, initialLocation: '/notes/yellow-note');
      await tester.pumpAndSettle();
      _expectPaper(tester, SynapsePaperTone.yellow);

      AutoRouter.of(tester.element(find.byType(NoteEditorScreen)))
          .navigatePath('/notes/pink-note');
      await tester.pumpAndSettle();
      _expectPaper(tester, SynapsePaperTone.pink);

      AutoRouter.of(tester.element(find.byType(NoteEditorScreen)))
          .navigatePath('/notes/yellow-note');
      await tester.pumpAndSettle();
      _expectPaper(tester, SynapsePaperTone.yellow);
    });

    for (final paper in <String?>[null, 'chartreuse']) {
      testWidgets(
        'a ${paper == null ? 'missing' : 'legacy'} paper uses the default',
        (tester) async {
          final database = createTestDatabase();
          addTearDown(database.close);
          await _seedPaperNote(
            database,
            id: 'probe',
            title: 'Probe note',
            body: 'A short note.',
            paper: paper,
          );

          usePhoneScreen(tester);
          await pumpApp(tester, database, initialLocation: '/notes/probe');
          await tester.pumpAndSettle();

          _expectPaper(tester, SynapsePaperTone.fallback);
        },
      );
    }

    testWidgets('the read view draws its text in the paper ink', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await _seedPaperNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'A **bold** word.',
        paper: 'pink',
      );

      usePhoneScreen(tester);
      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await tester.pumpAndSettle();
      await tapRead(tester);

      final text = find.textContaining('A bold word.', findRichText: true);
      expect(text, findsOneWidget);

      final colors = <Color?>[];
      tester.widget<RichText>(text).text.visitChildren((span) {
        if (span is TextSpan) colors.add(span.style?.color);
        return true;
      });
      expect(
        colors,
        contains(SynapsePaperTone.pink.ink),
        reason: 'the read view used the theme ink instead of the paper ink',
      );
    });

    testWidgets('the paper stays painted with the keyboard up and down', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await _seedPaperNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'A short note.',
        paper: 'peach',
      );
      await _openWithKeyboard(tester, database);
      _expectPaper(tester, SynapsePaperTone.peach);

      await setKeyboard(tester, up: false);
      _expectPaper(tester, SynapsePaperTone.peach);

      await setKeyboard(tester, up: true);
      _expectPaper(tester, SynapsePaperTone.peach);
    });
  });

  group('the editing session', () {
    testWidgets('keeps the body focused and the caret where it was', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'One line.\nSecond line.',
      );
      await _openWithKeyboard(tester, database);

      final controller = richBodyController(tester)!;
      controller.updateSelection(
        const TextSelection(baseOffset: 4, extentOffset: 8),
        quill.ChangeSource.local,
      );
      await tester.pump();
      final selection = controller.selection;

      await _openPicker(tester);

      expect(richBodyEditor(tester)!.focusNode.hasFocus, isFalse);

      await tester.tap(_swatch(SynapsePaperTone.blue));
      await tester.pumpAndSettle();

      expect(_dialog(), findsNothing);
      expect(
        richBodyEditor(tester)!.focusNode.hasFocus,
        isTrue,
        reason: 'the reader was not put back into the body',
      );
      expect(
        controller.selection,
        selection,
        reason: 'the caret moved while the dialogue was open',
      );
      expect(
        controller.document.toPlainText(),
        'One line.\nSecond line.\n',
        reason: 'a colour change must not edit the document',
      );

      expect(toolbar(), findsOneWidget);
    });
  });

  group('light and dark', () {
    for (final brightness in Brightness.values) {
      testWidgets('the dialogue follows the ${brightness.name} theme', (
        tester,
      ) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final database = createTestDatabase();
        addTearDown(database.close);
        await seedNote(
          database,
          id: 'probe',
          title: 'Probe note',
          body: 'A short note.',
        );
        await _openWithKeyboard(tester, database);
        await _openPicker(tester);

        final dialog = tester.widget<Dialog>(_dialog());
        final theme = Theme.of(tester.element(_dialog()));
        final expectedSurface = theme.extension<SynapseColors>()!.surface;
        expect(
          dialog.backgroundColor,
          expectedSurface,
          reason: 'the picker does not use the app\'s raised surface',
        );

        final materials = tester.widgetList<Material>(
          find.descendant(of: _dialog(), matching: find.byType(Material)),
        );
        expect(
          materials.map((material) => material.color),
          contains(expectedSurface),
          reason: 'the dialogue\'s material is not the theme\'s surface',
        );

        for (final tone in SynapsePaperPalette.tones) {
          expect(
            tester
                .widget<DecoratedBox>(
                  find.descendant(
                    of: _swatch(tone),
                    matching: find.byType(DecoratedBox),
                  ),
                )
                .decoration,
            isA<BoxDecoration>().having(
              (decoration) => decoration.color,
              'paper',
              tone.paper,
            ),
          );
        }
      });
    }

    testWidgets('every swatch\'s check is legible on its own tone, in both '
        'themes', (tester) async {
      for (final theme in [SynapseTheme.light, SynapseTheme.dark]) {
        for (final tone in SynapsePaperPalette.tones) {
          await tester.pumpWidget(_pickerHost(theme, tone));
          await tester.tap(find.text('open picker'));
          await tester.pumpAndSettle();

          final check = _checkIn(_swatch(tone));
          expect(
            check,
            findsOneWidget,
            reason: '${tone.id} has no check in ${theme.brightness.name}',
          );
          final icon = tester.widget<Icon>(check);
          expect(
            icon.color,
            tone.ink,
            reason:
                'the check is not drawn in the tone\'s contrast-checked ink',
          );
          expect(
            contrastRatio(icon.color!, tone.paper),
            greaterThanOrEqualTo(ContrastFloor.body.minimum),
            reason:
                'the check on ${tone.id} is unreadable in '
                '${theme.brightness.name}',
          );

          final decoration =
              tester
                      .widget<DecoratedBox>(
                        find.descendant(
                          of: _swatch(tone),
                          matching: find.byType(DecoratedBox),
                        ),
                      )
                      .decoration
                  as BoxDecoration;
          final border = decoration.border! as Border;
          expect(
            border.top.color,
            tone.ink,
            reason: 'the selected ring is not the tone\'s ink',
          );

          await tester.tap(_swatch(tone));
          await tester.pumpAndSettle();
          expect(_dialog(), findsNothing);
        }
      }
    });
  });
}

Widget _pickerHost(ThemeData theme, SynapsePaperTone selected) => MaterialApp(
  theme: theme,
  home: Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => showNoteColorPicker(context, selected: selected),
          child: const Text('open picker'),
        ),
      ),
    ),
  ),
);
