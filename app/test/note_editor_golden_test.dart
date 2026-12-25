@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/domain/attachment_picker.dart';
import 'package:synapse_app/main.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/presentation/editor/note_editor_screen.dart';
import 'package:synapse_app/presentation/editor/note_editing_toolbar.dart';
import 'package:synapse_app/presentation/notebook/note_tag_picker.dart';

import 'note_editor_toolbar_test.dart' show toolbarKey;
import 'notes_flow_test.dart' show seedNote, settleSave;
import 'related_notes_screen_test.dart'
    show
        note,
        readBody,
        readId,
        readTitle,
        relatedBody,
        relatedId,
        relatedTitle,
        seedIndexed;
import 'support/golden_support.dart';
import 'support/image_bytes.dart';
import 'support/note_body.dart';
import 'support/test_harness.dart';

const double _phoneWidth = 390;
const double _phoneHeight = 780;

const double _keyboardHeight = 300;

const String _restBody =
    'The chain is stretched past 0.75 percent, so it needs replacing '
    'rather than adjusting.\n'
    '\n'
    'The rear cassette is fine. The waxed chain shed most of its grit on the '
    'last wet ride, and the jockey wheels are still smooth.';

void useGoldenPhone(
  WidgetTester tester, {
  Brightness brightness = Brightness.light,
}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(_phoneWidth, _phoneHeight);
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
}

Finder theScreen() => find.byType(SynapseApp);

Future<void> record(WidgetTester tester, String name) async {
  await expectLater(theScreen(), matchesGoldenFile('goldens/$name'));
}

Future<void> setKeyboardInset(WidgetTester tester, {required bool up}) async {
  tester.view.viewInsets = FakeViewPadding(
    bottom: up ? _keyboardHeight * tester.view.devicePixelRatio : 0,
  );
  await tester.pumpAndSettle();
}

Future<void> openNote(
  WidgetTester tester,
  AppDatabase database,
  String id,
) async {
  await pumpApp(tester, database, initialLocation: '/notes/$id');
  await tester.pumpAndSettle();
}

Future<void> focusAndRaiseInset(WidgetTester tester) async {
  richBodyEditor(tester)!.focusNode.requestFocus();
  await tester.pump();
  await setKeyboardInset(tester, up: true);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    ensureGoldenDirectory();
    await loadTestFonts();
  });

  testWidgets('the editor at rest, light: keyboard down', (tester) async {
    useGoldenPhone(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(
      database,
      id: 'rest',
      title: 'Bike maintenance',
      body: _restBody,
    );

    await openNote(tester, database, 'rest');
    await record(tester, 'note_editor_rest_light.png');
  });

  testWidgets('the editor at rest, dark: the same note, the other theme', (
    tester,
  ) async {
    useGoldenPhone(tester, brightness: Brightness.dark);
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(
      database,
      id: 'rest',
      title: 'Bike maintenance',
      body: _restBody,
    );

    await openNote(tester, database, 'rest');
    await record(tester, 'note_editor_rest_dark.png');
  });

  testWidgets('the checklist in dark: the boxes are the note paper and ink', (
    tester,
  ) async {
    useGoldenPhone(tester, brightness: Brightness.dark);
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(
      database,
      id: 'checklist',
      title: 'Shopping',
      body: '- [ ] milk\n- [x] eggs\n',
    );

    await openNote(tester, database, 'checklist');
    final boxes = find.byType(quill.QuillCheckboxPoint);
    expect(
      boxes,
      findsNWidgets(2),
      reason: 'the image is of the two box states, so both have to be in it',
    );

    final open = tester.widget<Icon>(
      find.descendant(of: boxes.at(0), matching: find.byType(Icon)),
    );
    expect(open.icon, LucideIcons.square);
    await record(tester, 'note_editor_checklist_dark.png');
  });

  testWidgets('the metadata row collapsed: the summary is all it says', (
    tester,
  ) async {
    useGoldenPhone(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(
      database,
      id: 'rows',
      title: 'Move-in day',
      body: 'The keys are in the third drawer of the kitchen dresser.',
    );
    await repositoryOf(createTestContainer(database))
        .setTagsOn('rows', const ['kitchen', 'home']);

    await openNote(tester, database, 'rows');
    expect(
      find.text('2 tags'),
      findsOneWidget,
      reason: 'the collapsed row summarises; this image is of that summary',
    );
    await record(tester, 'note_editor_metadata_collapsed.png');
  });

  testWidgets('the tag picker open over the editor', (tester) async {
    useGoldenPhone(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(
      database,
      id: 'rows',
      title: 'Move-in day',
      body: 'The keys are in the third drawer of the kitchen dresser.',
    );
    await repositoryOf(createTestContainer(database))
        .setTagsOn('rows', const ['kitchen', 'home']);

    await seedNote(
      database,
      id: 'elsewhere',
      title: 'Elsewhere',
      body: 'A note with its own tag.',
    );
    await repositoryOf(createTestContainer(database))
        .setTagsOn('elsewhere', const ['garden']);

    await openNote(tester, database, 'rows');

    await focusAndRaiseInset(tester);

    await tester.ensureVisible(toolbarKey('Tags'));
    await tester.pumpAndSettle();
    await tester.tap(toolbarKey('Tags'));
    await tester.pumpAndSettle();

    expect(find.byType(NoteTagPickerSheet), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(NoteTagPickerSheet),
        matching: find.text('#garden'),
      ),
      findsNothing,
      reason: "another note's tag must not be a row in this note's sheet",
    );
    await record(tester, 'note_editor_tag_picker_open.png');
  });

  testWidgets('a note with an inline image', (tester) async {
    useGoldenPhone(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(
      database,
      id: 'basil',
      title: 'Basil on the sill',
      body: 'The basil is thriving.',
    );

    final attached = await repositoryOf(
      createTestContainer(database),
    ).attachImage(noteId: 'basil', picked: ImagePickResult.picked(tinyPng()));
    final attachmentId = attached.valueOrNull?.id;
    expect(attachmentId, isNotNull, reason: 'the image must be stored first');

    await seedNote(
      database,
      id: 'basil',
      title: 'Basil on the sill',
      body:
          'The basil on the windowsill is thriving.\n'
          '\n'
          '![image](synapse-attachment:$attachmentId)\n'
          '\n'
          'I moved it to the terracotta flowerpot.',
    );

    await pumpApp(tester, database, initialLocation: '/notes/basil');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();

    await record(tester, 'note_editor_inline_image.png');
  });

  testWidgets('the toolbar up over a simulated keyboard inset', (tester) async {
    useGoldenPhone(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    final container = createTestContainer(database);
    await seedNote(
      database,
      id: 'rest',
      title: 'Bike maintenance',
      body: _restBody,
    );

    await repositoryOf(container).setTagsOn('rest', const ['bike', 'chain']);
    await seedIndexed(container, [note('neighbour', 'Chain wear', _restBody)]);

    await openNote(tester, database, 'rest');
    await focusAndRaiseInset(tester);

    final bar = find.byKey(noteEditingToolbar);
    final strip = find.byKey(noteEditorBottomStrip);
    expect(
      bar,
      findsOneWidget,
      reason: 'the image is of the bar, so the bar has to be up in it',
    );
    expect(
      strip,
      findsOneWidget,
      reason: 'the image is of the strip above the bar, so it has to be up',
    );
    expect(find.text('2 tags'), findsOneWidget);
    expect(find.text('See related notes'), findsOneWidget);

    expect(tester.getRect(strip).bottom, tester.getRect(bar).top);
    await record(tester, 'note_editor_toolbar_simulated_keyboard.png');
  });

  testWidgets('the tag count at 2× text scale', (tester) async {
    useGoldenPhone(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(
      database,
      id: 'rows',
      title: 'Move-in day',
      body: 'The keys are in the third drawer of the kitchen dresser.',
    );
    await repositoryOf(createTestContainer(database))
        .setTagsOn('rows', const ['kitchen', 'home']);

    await openNote(tester, database, 'rows');

    expect(find.text('2 tags'), findsOneWidget);
    expect(find.text('No images'), findsNothing);

    final indicator = find.byWidgetPredicate(
      (widget) =>
          widget is Tooltip &&
              (widget.message?.contains('searchable by meaning') ?? false) ||
          widget is Tooltip &&
              (widget.message?.contains('awaiting embedding') ?? false),
    );
    expect(
      indicator,
      findsNothing,
      reason:
          'the embedding-pipeline status is no longer surfaced in the editor',
    );
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    expect(
      tester.getRect(find.text('2 tags')).right,
      lessThanOrEqualTo(screen.width),
      reason:
          'the count is off screen at 2×, so the image would record a row the '
          'reader cannot read',
    );
    await record(tester, 'note_editor_metadata_large_text.png');
  });

  testWidgets('the See related notes button when one note is close', (
    tester,
  ) async {
    useGoldenPhone(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    final container = createTestContainer(database);

    await seedIndexed(container, [
      note(readId, readTitle, readBody),
      note(relatedId, relatedTitle, relatedBody),
    ]);

    await pumpApp(tester, database, initialLocation: '/notes/$readId');
    await tester.pumpAndSettle();

    final control = find.byKey(seeRelatedNotesButton);
    expect(
      control,
      findsOneWidget,
      reason: 'the image is of the button, so the button has to be in it',
    );
    expect(find.text('See related notes'), findsOneWidget);
    expect(find.byIcon(LucideIcons.chevron_right), findsNothing);
    expect(
      tester.getRect(control).bottom,
      lessThanOrEqualTo(_phoneHeight),
      reason: 'the button is below the fold, so the image would not show it',
    );

    expect(find.byType(NoteCard), findsNothing);
    await record(tester, 'note_editor_related_button.png');
  });

  testWidgets('the save status in the app bar, beside the overflow', (
    tester,
  ) async {
    useGoldenPhone(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(
      database,
      id: 'status',
      title: 'Bike maintenance',
      body: _restBody,
    );

    await openNote(tester, database, 'status');
    await typeBody(tester, 'A line the reader added after opening the note.');
    await settleSave(tester);

    final notice = find.byKey(saveStatusNotice);
    final overflow = find.byTooltip('More note actions');
    expect(
      notice,
      findsOneWidget,
      reason: 'the image is of the status, so the status has to be in it',
    );
    expect(
      find.ancestor(of: notice, matching: find.byType(AppBar)),
      findsOneWidget,
      reason: 'the image records the bar, so the status has to be in the bar',
    );
    expect(
      tester.getRect(notice).right,
      lessThanOrEqualTo(tester.getRect(overflow).left),
      reason: 'the status runs into the overflow control',
    );
    await record(tester, 'note_editor_save_status.png');
  });
}
