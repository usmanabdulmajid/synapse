library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/note_body_projection.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/domain/attachment_picker.dart';
import 'package:synapse_app/domain/attachments.dart';
import 'package:synapse_app/presentation/editor/note_inline_image.dart';
import 'package:synapse_app/presentation/notebook/note_attachments.dart';
import 'package:synapse_app/presentation/notebook/notes_providers.dart';

import 'note_editor_keyboard_inset_test.dart' show usePhoneScreen;
import 'note_editor_toolbar_test.dart' show focusAndRaiseKeyboard, toolbar;
import 'notes_flow_test.dart' show seedNote;
import 'support/fake_image_picker.dart';
import 'support/image_bytes.dart';
import 'support/note_body.dart';
import 'support/test_harness.dart';
import 'support/strings.dart';

final ImageAttachment _storedImage = ImageAttachment(
  id: 'new',
  noteId: 'probe',
  bytes: tinyPng(),
  mimeType: 'image/png',
);

NoteAttachments _listWithImage() => NoteAttachments(
  outcomes: [ShowableAttachment(_storedImage)],
  summary: const AttachmentSummary(total: 1, showable: 1),
);

Widget _scoped(
  Widget child,
  Future<NoteAttachments> Function(Ref ref) attachments,
) {
  return ProviderScope(
    overrides: [
      attachmentsOnNoteProvider.overrideWith((ref, noteId) => attachments(ref)),
    ],
    child: MaterialApp(home: Scaffold(body: child)),
  );
}

Widget _marker() => InlineAttachmentImage(
  noteId: 'probe',
  attachmentId: _storedImage.id,
  onRemove: (_) {},
);

({int image, int loading, int missing, int notice}) _shown() => (
  image: find.byType(Image).evaluate().length,
  loading: find.byType(CircularProgressIndicator).evaluate().length,
  missing: find.text(englishStrings.editorImageUnavailable).evaluate().length,
  notice: find
      .textContaining(englishStrings.editorImageUnavailable)
      .evaluate()
      .length,
);

const String _paragraphs =
    'The basil on the windowsill is thriving.\n'
    '\n'
    'I moved it to the terracotta flowerpot.\n'
    '\n'
    'The thermostat reads nineteen.\n';

Future<String?> _storedBody(AppDatabase database, String id) async =>
    (await database.noteById(id))?.body;

Future<void> _afterDebounce(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pumpAndSettle();
}

Finder _inlineImages() => find.byType(InlineAttachmentImage);

Future<void> _open(WidgetTester tester, AppDatabase database) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  await pumpApp(tester, database, initialLocation: '/notes/probe');
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  group('a dependency bump does not lose an image the reader can see', () {
    testWidgets('the image stays through the whole re-read', (tester) async {
      final held = Completer<NoteAttachments>();
      var reads = 0;
      await tester.pumpWidget(
        _scoped(_marker(), (ref) {
          ref.watch(libraryRevisionProvider);
          reads += 1;
          return reads == 1 ? Future.value(_listWithImage()) : held.future;
        }),
      );
      await tester.pump();
      expect(
        _shown().image,
        1,
        reason: 'the test needs the image on screen before the re-read starts',
      );

      final container = ProviderScope.containerOf(
        tester.element(_inlineImages()),
      );
      container.read(libraryRevisionProvider.notifier).bump();
      await tester.pump();

      final window = _shown();
      expect(
        window.image,
        1,
        reason:
            'an image the reader was looking at vanished while the note\'s '
            'attachment list was re-read',
      );
      expect(
        window.loading,
        0,
        reason: 'the list carries the image, so there is nothing to wait for',
      );
      expect(window.missing, 0);
      expect(
        find.byType(InlineNotice),
        findsNothing,
        reason: 'the re-read must not replace the image with a notice',
      );

      held.complete(_listWithImage());
      await tester.pump();
      await tester.pump();
      expect(_shown().image, 1);
    });

    testWidgets('a re-read that fails keeps the image it already had', (
      tester,
    ) async {
      final held = Completer<NoteAttachments>();
      var reads = 0;
      await tester.pumpWidget(
        _scoped(_marker(), (ref) {
          ref.watch(libraryRevisionProvider);
          reads += 1;
          return reads == 1 ? Future.value(_listWithImage()) : held.future;
        }),
      );
      await tester.pump();
      expect(_shown().image, 1);

      final container = ProviderScope.containerOf(
        tester.element(_inlineImages()),
      );
      container.read(libraryRevisionProvider.notifier).bump();
      await tester.pump();

      held.completeError(StateError('storage failed'));
      await tester.pump();
      await tester.pump();

      final after = _shown();
      expect(
        after.image,
        1,
        reason:
            'a failed re-read blanked an image whose bytes were already in the '
            'last list — the "permanently wrong" half of the symptom',
      );
      expect(after.missing, 0);
      expect(after.notice, 0, reason: 'the reader is not told it is gone');
    });
  });

  group('an absence waits for a settled list', () {
    testWidgets('a reloading absence is a placeholder, never "not available"', (
      tester,
    ) async {
      final held = Completer<NoteAttachments>();
      var reads = 0;
      await tester.pumpWidget(
        _scoped(_marker(), (ref) {
          ref.watch(libraryRevisionProvider);
          reads += 1;
          return reads == 1 ? Future.value(NoteAttachments.none) : held.future;
        }),
      );
      await tester.pump();
      expect(
        _shown().missing,
        1,
        reason: 'the settled list has no such attachment, so absence is a fact',
      );

      final container = ProviderScope.containerOf(
        tester.element(_inlineImages()),
      );
      container.read(libraryRevisionProvider.notifier).bump();
      await tester.pump();

      final window = _shown();
      expect(
        window.missing,
        0,
        reason:
            'the list is being re-read and does not yet hold the attachment: '
            'that is not an absence',
      );
      expect(
        window.loading,
        1,
        reason: 'the reader is told the answer is still coming',
      );

      held.complete(_listWithImage());
      await tester.pump();
      await tester.pump();
      expect(_shown().image, 1, reason: 'the read completed with the image');
    });

    testWidgets(
      'a refreshing absence is a placeholder, never "not available"',
      (tester) async {
        final held = Completer<NoteAttachments>();
        var reads = 0;
        await tester.pumpWidget(
          _scoped(_marker(), (ref) {
            reads += 1;
            return reads == 1
                ? Future.value(NoteAttachments.none)
                : held.future;
          }),
        );
        await tester.pump();
        expect(_shown().missing, 1);

        final container = ProviderScope.containerOf(
          tester.element(_inlineImages()),
        );
        container.refresh(attachmentsOnNoteProvider('probe'));
        await tester.pump();

        expect(
          _shown().missing,
          0,
          reason:
              'a refresh re-wrapped the previous list as data and the widget '
              'called the attachment missing',
        );
        expect(_shown().loading, 1);

        held.complete(_listWithImage());
        await tester.pump();
        await tester.pump();
        expect(_shown().image, 1);
      },
    );

    testWidgets('a failed re-read reports the failure, not an absence', (
      tester,
    ) async {
      final held = Completer<NoteAttachments>();
      var reads = 0;
      await tester.pumpWidget(
        _scoped(_marker(), (ref) {
          ref.watch(libraryRevisionProvider);
          reads += 1;
          return reads == 1 ? Future.value(NoteAttachments.none) : held.future;
        }),
      );
      await tester.pump();
      expect(_shown().missing, 1);

      final container = ProviderScope.containerOf(
        tester.element(_inlineImages()),
      );
      container.read(libraryRevisionProvider.notifier).bump();
      await tester.pump();
      held.completeError(StateError('storage failed'));
      await tester.pump();
      await tester.pump();

      expect(
        _shown().notice,
        0,
        reason:
            'the list never settled, so nothing established that the image is '
            'gone — the failure is the fact, not the absence',
      );
      expect(
        find.text(englishStrings.editorImageUnreadable),
        findsOneWidget,
        reason: 'the failure itself has to be stated',
      );
    });
  });

  group('the lifecycle, asserted on the stored row', () {
    test('a removed marker on a reopened note is gone, not an empty id', () {
      const stored =
          'The basil on the windowsill is thriving.\n'
          '\n'
          '![image](synapse-attachment:aaaa)\n'
          '\n'
          'The thermostat reads nineteen.\n';
      final body = RichTextBody.fromSource(stored);
      addTearDown(body.dispose);

      expect(body.removeImageMarker('aaaa'), isTrue);
      expect(
        body.markdown(),
        'The basil on the windowsill is thriving.\n'
        '\n'
        'The thermostat reads nineteen.\n',
        reason: 'the removal did not reach the stored row',
      );
    });

    testWidgets('attach, rebuild, reopen, remove, save, reopen', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'probe', title: 'Probe', body: _paragraphs);
      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/probe',
        imagePicker: FakeImagePicker(ImagePickResult.picked(tinyPng())),
      );

      final controller = richBodyController(tester)!;
      controller.updateSelection(
        TextSelection.collapsed(
          offset: controller.document.toPlainText().indexOf('The thermostat'),
        ),
        quill.ChangeSource.local,
      );
      await focusAndRaiseKeyboard(tester);
      await tester.tap(
        find.descendant(of: toolbar(), matching: find.byTooltip('Image')),
      );
      await tester.pump();
      await _afterDebounce(tester);

      final attached = await _storedBody(database, 'probe');
      final id = RegExp(r'!\[image\]\(synapse-attachment:([^)]+)\)')
          .firstMatch(attached ?? '')
          ?.group(1);
      expect(id, isNotNull, reason: 'the stored row is "$attached"');
      expect(
        _inlineImages(),
        findsOneWidget,
        reason: 'the image the reader just attached is not drawn',
      );
      expect(
        await database.attachmentById(id!),
        isNotNull,
        reason: 'the marker references a row that does not exist',
      );

      controller.updateSelection(
        const TextSelection.collapsed(offset: 0),
        quill.ChangeSource.local,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        _inlineImages(),
        findsOneWidget,
        reason: 'an editor rebuild after the attach lost the image',
      );

      await _open(tester, database);
      expect(
        _inlineImages(),
        findsOneWidget,
        reason:
            'the note reopened without drawing the marker its stored row holds',
      );
      expect(await _storedBody(database, 'probe'), attached);

      await tester.tap(find.byKey(inlineImageRemoveControl));
      await tester.pump();
      await _afterDebounce(tester);
      expect(_inlineImages(), findsNothing);
      expect(
        await _storedBody(database, 'probe'),
        _paragraphs,
        reason: 'the removal did not reach the stored row',
      );

      await _open(tester, database);
      expect(
        _inlineImages(),
        findsNothing,
        reason: 'the removed marker came back after a reopen',
      );
      final reopened = await _storedBody(database, 'probe');
      expect(
        reopened,
        _paragraphs,
        reason: 'the removed marker reappeared on the stored row: "$reopened"',
      );
      expect(
        await database.attachmentById(id),
        isNotNull,
        reason:
            'removing a marker deleted the attachment its other markers '
            'could still reference',
      );
    });
  });
}
