library;

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/secret_store.dart';
import 'package:synapse_app/domain/attachment_picker.dart';
import 'package:synapse_app/domain/attachments.dart';
import 'package:synapse_app/injection.dart';
import 'package:synapse_app/presentation/editor/note_inline_image.dart';
import 'package:synapse_app/presentation/notebook/note_attachments.dart';

import 'note_editor_keyboard_inset_test.dart' show usePhoneScreen;
import 'note_editor_toolbar_test.dart' show focusAndRaiseKeyboard, toolbar;
import 'notes_flow_test.dart' show seedNote;
import 'support/fake_image_picker.dart';
import 'support/image_bytes.dart';
import 'support/note_body.dart';
import 'support/test_harness.dart';
import 'support/strings.dart';

Widget scoped(Widget child, AppDatabase database) => ProviderScope(
  overrides: [
    appDatabaseProvider.overrideWithValue(database),
    secretStoreProvider.overrideWithValue(InMemorySecretStore()),
    isPublicDemoProvider.overrideWithValue(false),
  ],
  child: MaterialApp(home: Scaffold(body: child)),
);

Finder imageKey() =>
    find.descendant(of: toolbar(), matching: find.byTooltip('Image'));

void _noRemoval(String attachmentId) {}

const String _paragraphs =
    'The basil on the windowsill is thriving.\n'
    '\n'
    'I moved it to the terracotta flowerpot.\n'
    '\n'
    'The thermostat reads nineteen.';

const String _oneParagraph = 'The basil is thriving.';

int _at(String plain, String line) {
  final at = plain.indexOf(line);
  if (at < 0) throw StateError('no line starting "$line"');
  return at;
}

Future<void> _afterDebounce(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pumpAndSettle();
}

Future<String?> _storedBody(AppDatabase database, String id) async =>
    (await database.noteById(id))?.body;

void main() {
  group('the attach action answers with the id it stored', () {
    test('a picked image comes back with the id of the stored row', () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'probe', title: 'Probe', body: 'A note.\n');
      final container = createTestContainer(
        database,
        imagePicker: FakeImagePicker(ImagePickResult.picked(tinyPng())),
      );

      final outcome = await container
          .read(attachmentActionsProvider)
          .attach('probe');

      expect(outcome.failure, isNull);
      expect(
        outcome.attachmentId,
        isNotNull,
        reason:
            'the toolbar has to know which attachment it just stored, or the '
            'marker it writes references nothing',
      );
      final stored = await repositoryOf(container).attachmentsOn('probe');
      expect(
        stored.valueOrNull!.outcomes
            .whereType<ShowableAttachment>()
            .single
            .attachment
            .id,
        outcome.attachmentId,
        reason: 'the id must be the row that was actually written',
      );
    });

    test('a cancelled pick returns no id and no failure', () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'probe', title: 'Probe', body: 'A note.\n');
      final container = createTestContainer(
        database,
        imagePicker: FakeImagePicker(const ImagePickResult.cancelled()),
      );

      final outcome = await container
          .read(attachmentActionsProvider)
          .attach('probe');

      expect(outcome.stored, isFalse);
      expect(
        outcome.failure,
        isNull,
        reason: 'cancelling is not an error, and must not be reported as one',
      );
      expect(await database.attachmentCount(), 0);
    });

    testWidgets('a refusal from the toolbar is stated on the note', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'probe', title: 'Probe', body: 'A note.\n');
      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/probe',
        imagePicker: FakeImagePicker(ImagePickResult.picked(notAnImage())),
      );

      await focusAndRaiseKeyboard(tester);
      await tester.tap(imageKey());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.byKey(inlineImageFailureNotice),
        findsOneWidget,
        reason:
            'a refusal has to be said, or the reader is left with an image '
            'that did not appear and no reason why',
      );
      expect(await database.attachmentCount(), 0);
    });

    testWidgets('a cancelled pick says nothing at all', (tester) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'probe', title: 'Probe', body: 'A note.\n');
      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/probe',
        imagePicker: FakeImagePicker(const ImagePickResult.cancelled()),
      );

      await focusAndRaiseKeyboard(tester);
      await tester.tap(imageKey());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.byKey(inlineImageFailureNotice),
        findsNothing,
        reason: 'cancelling is not an error, and nothing may say it is',
      );
      final stored = await database.noteById('probe');
      expect(stored?.body, 'A note.\n');
    });

    test('a refusal returns the failure and stores nothing', () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'probe', title: 'Probe', body: 'A note.\n');
      final container = createTestContainer(
        database,
        imagePicker: FakeImagePicker(ImagePickResult.picked(notAnImage())),
      );

      final outcome = await container
          .read(attachmentActionsProvider)
          .attach('probe');

      expect(outcome.stored, isFalse);
      expect(outcome.failure, isNotNull);
      expect(await database.attachmentCount(), 0);
    });
  });

  group('the embed builder', () {
    testWidgets('resolves the marker id to the bytes the repository holds', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(
        database,
        imagePicker: FakeImagePicker(ImagePickResult.picked(tinyPng())),
      );
      await seedNote(database, id: 'probe', title: 'Probe', body: 'A note.\n');
      final attached = await container
          .read(attachmentActionsProvider)
          .attach('probe');
      final id = attached.attachmentId!;

      await tester.pumpWidget(
        scoped(
          InlineAttachmentImage(
            noteId: 'probe',
            attachmentId: id,

            onRemove: (_) {},
          ),
          database,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.byType(Image),
        findsOneWidget,
        reason: 'the resolved attachment is drawn as a picture',
      );
      final image = tester.widget<Image>(find.byType(Image));
      expect(
        image.width,
        double.infinity,
        reason:
            'the content width is the note\'s, so the picture never overflows '
            'the column it is written in',
      );
      expect(
        image.fit,
        BoxFit.contain,
        reason:
            'no height is set, so the aspect ratio is what decides the box — '
            'which is what "preserved" means for a picture in a column',
      );
    });

    testWidgets('a marker whose attachment is gone states the absence', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'probe', title: 'Probe', body: 'A note.\n');

      await tester.pumpWidget(
        scoped(
          const InlineAttachmentImage(
            noteId: 'probe',
            attachmentId: 'gone',
            onRemove: _noRemoval,
          ),
          database,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.text(englishStrings.editorImageUnavailable),
        findsOneWidget,
        reason:
            'a marker with no attachment names the absence — not nothing, '
            'because a hole is indistinguishable from a note that never had an '
            'image, and not a broken image either',
      );
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('the editor installs the builder for image embeds', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'probe', title: 'Probe', body: 'A note.\n');
      await pumpApp(tester, database, initialLocation: '/notes/probe');

      final editor = richBodyEditor(tester);
      expect(
        editor,
        isNotNull,
        reason: 'the note has to open richly or the seam is not the one tested',
      );
      final builders = editor!.config.embedBuilders?.toList() ?? [];
      expect(
        builders.map((builder) => builder.key),
        contains('image'),
        reason:
            'the editor must install a builder for the embed type the bridge '
            'writes, or a marker in the note is an invisible hole',
      );
      expect(builders.whereType<InlineImageEmbedBuilder>(), isNotEmpty);
      final installed = builders.whereType<InlineImageEmbedBuilder>().single;
      expect(
        installed.noteId,
        'probe',
        reason:
            'the builder resolves the id under the note it is drawn in, so a '
            'note opened later cannot resolve another note\'s attachments',
      );
    });
  });

  group('the Image key puts the image at the caret', () {
    testWidgets('mid-note, with the text around it byte-identical', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      final picker = FakeImagePicker(ImagePickResult.picked(tinyPng()));
      await seedNote(database, id: 'probe', title: 'Probe', body: _paragraphs);
      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/probe',
        imagePicker: picker,
      );
      final controller = richBodyController(tester)!;

      final caret = _at(controller.document.toPlainText(), 'The thermostat');
      controller.updateSelection(
        TextSelection.collapsed(offset: caret),
        quill.ChangeSource.local,
      );
      await focusAndRaiseKeyboard(tester);

      await tester.tap(imageKey());
      await tester.pump();
      await _afterDebounce(tester);

      expect(
        picker.calls,
        1,
        reason:
            'the key has to reach the attach path, or nothing else here is '
            'about the toolbar',
      );
      final stored = await _storedBody(database, 'probe');
      final id = RegExp(r'!\[image\]\(synapse-attachment:([^)]+)\)')
          .firstMatch(stored ?? '')
          ?.group(1);
      expect(
        id,
        isNotNull,
        reason:
            'the image was picked and nothing references it: the stored row is '
            '"$stored"',
      );
      expect(
        stored,
        'The basil on the windowsill is thriving.\n'
        '\n'
        'I moved it to the terracotta flowerpot.\n'
        '\n'
        '![image](synapse-attachment:$id)\n'
        '\n'
        'The thermostat reads nineteen.',
        reason:
            'the marker did not land on its own line at the caret, or the text '
            'around it was rewritten',
      );
    });

    testWidgets(
      'a second image lands at the second caret, the first untouched',
      (tester) async {
        usePhoneScreen(tester);
        final database = createTestDatabase();
        addTearDown(database.close);
        final picker = FakeImagePicker(ImagePickResult.picked(tinyPng()));
        await seedNote(
          database,
          id: 'probe',
          title: 'Probe',
          body: _paragraphs,
        );
        await pumpApp(
          tester,
          database,
          initialLocation: '/notes/probe',
          imagePicker: picker,
        );
        final controller = richBodyController(tester)!;

        controller.updateSelection(
          TextSelection.collapsed(
            offset: _at(controller.document.toPlainText(), 'The basil'),
          ),
          quill.ChangeSource.local,
        );
        await focusAndRaiseKeyboard(tester);
        await tester.tap(imageKey());
        await tester.pump();
        await _afterDebounce(tester);
        final afterFirst = await _storedBody(database, 'probe');
        final firstId = RegExp(r'!\[image\]\(synapse-attachment:([^)]+)\)')
            .firstMatch(afterFirst ?? '')
            ?.group(1);
        expect(firstId, isNotNull, reason: 'the first image must be placed');

        final plain = controller.document.toPlainText();
        controller.updateSelection(
          TextSelection.collapsed(offset: _at(plain, 'The thermostat')),
          quill.ChangeSource.local,
        );
        await tester.tap(imageKey());
        await tester.pump();
        await _afterDebounce(tester);

        final stored = await _storedBody(database, 'probe');
        final ids = RegExp(r'!\[image\]\(synapse-attachment:([^)]+)\)')
            .allMatches(stored ?? '')
            .map((match) => match.group(1))
            .toList();
        expect(
          ids,
          hasLength(2),
          reason:
              'the second image was not placed: the stored row is "$stored"',
        );
        expect(
          ids.first,
          firstId,
          reason:
              'the first marker is not the one the first insert wrote, so the '
              'second insert rewrote it rather than adding beside it',
        );
        expect(
          ids[0],
          isNot(ids[1]),
          reason:
              'two rows were stored, so the two '
              'markers must reference two different attachments',
        );
        expect(
          stored,
          '![image](synapse-attachment:${ids[0]})\n'
          '\n'
          'The basil on the windowsill is thriving.\n'
          '\n'
          'I moved it to the terracotta flowerpot.\n'
          '\n'
          '![image](synapse-attachment:${ids[1]})\n'
          '\n'
          'The thermostat reads nineteen.',
          reason:
              'the two markers are not at the two positions the carets named — '
              'this is the assertion that proves position rather than order',
        );

        expect(
          find.byType(InlineAttachmentImage),
          findsNWidgets(2),
          reason: 'the two markers are stored but do not draw two pictures',
        );
      },
    );

    testWidgets('cancelling leaves the stored note byte-identical', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      final picker = FakeImagePicker(const ImagePickResult.cancelled());
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe',
        body: _oneParagraph,
      );
      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/probe',
        imagePicker: picker,
      );
      final controller = richBodyController(tester)!;
      controller.updateSelection(
        TextSelection.collapsed(
          offset: _at(controller.document.toPlainText(), 'thriving'),
        ),
        quill.ChangeSource.local,
      );
      await focusAndRaiseKeyboard(tester);

      await tester.tap(imageKey());
      await tester.pump();
      await _afterDebounce(tester);

      expect(picker.calls, 1, reason: 'the picker has to have been asked');
      expect(
        await _storedBody(database, 'probe'),
        _oneParagraph,
        reason:
            'a cancelled pick wrote to the note: there is no path that stores a '
            'marker for a pick that stored no bytes',
      );
      expect(
        find.byKey(inlineImageFailureNotice),
        findsNothing,
        reason: 'cancelling is not an error, and nothing may say it is',
      );
      expect(await database.attachmentCount(), 0);
    });

    testWidgets('a refused file stores nothing and is reported on the note', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe',
        body: _oneParagraph,
      );
      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/probe',
        imagePicker: FakeImagePicker(ImagePickResult.picked(notAnImage())),
      );
      final controller = richBodyController(tester)!;
      controller.updateSelection(
        TextSelection.collapsed(
          offset: _at(controller.document.toPlainText(), 'thriving'),
        ),
        quill.ChangeSource.local,
      );
      await focusAndRaiseKeyboard(tester);

      await tester.tap(imageKey());
      await tester.pump();
      await _afterDebounce(tester);

      expect(
        find.byKey(inlineImageFailureNotice),
        findsOneWidget,
        reason:
            'a refusal has to be said where the insertion happens, or the '
            'reader is left with an image that did not appear and no reason why',
      );
      expect(await database.attachmentCount(), 0);
      expect(
        await _storedBody(database, 'probe'),
        _oneParagraph,
        reason:
            'a refused file wrote a marker that references a row that does not '
            'exist',
      );
    });
  });
}
