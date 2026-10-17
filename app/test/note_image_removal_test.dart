library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/note_body_projection.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/domain/attachment_picker.dart';
import 'package:synapse_app/presentation/editor/note_inline_image.dart';

import 'note_editor_keyboard_inset_test.dart' show usePhoneScreen;
import 'note_editor_toolbar_test.dart' show focusAndRaiseKeyboard, toolbar;
import 'notes_flow_test.dart' show seedNote;
import 'support/accessibility.dart';
import 'support/fake_image_picker.dart';
import 'support/image_bytes.dart';
import 'support/note_body.dart';
import 'support/test_harness.dart';

const String _paragraphs =
    'The basil on the windowsill is thriving.\n'
    '\n'
    'I moved it to the terracotta flowerpot.\n'
    '\n'
    'The thermostat reads nineteen.\n';

const String _markerPrefix = '![image](synapse-attachment:';

Finder _imageKey() =>
    find.descendant(of: toolbar(), matching: find.byTooltip('Image'));

Finder _inlineImages() => find.byType(InlineAttachmentImage);

Finder _removeControl() => find.descendant(
  of: _inlineImages().first,
  matching: find.byKey(inlineImageRemoveControl),
);

int _startOf(String plain, String line) {
  final at = plain.indexOf(line);
  if (at < 0) throw StateError('no line starting "$line"');
  return at;
}

List<String> _markerIds(String body) =>
    RegExp('${RegExp.escape(_markerPrefix)}([^)]+)\\)')
        .allMatches(body)
        .map((match) => match.group(1)!)
        .toList();

Future<void> _afterDebounce(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pumpAndSettle();
}

Future<String?> _storedBody(AppDatabase database, String id) async =>
    (await database.noteById(id))?.body;

Future<(AppDatabase, String)> _editorWithOneImage(WidgetTester tester) async {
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
      offset: _startOf(controller.document.toPlainText(), 'The thermostat'),
    ),
    quill.ChangeSource.local,
  );
  await focusAndRaiseKeyboard(tester);
  await tester.tap(_imageKey());
  await tester.pump();
  await _afterDebounce(tester);

  final stored = await _storedBody(database, 'probe');
  final ids = _markerIds(stored ?? '');
  expect(
    ids,
    hasLength(1),
    reason:
        'the image has to be in the note before this file can remove it: '
        'the stored row is "$stored"',
  );
  return (database, ids.single);
}

void main() {
  group('the picture carries its own remove control', () {
    testWidgets('it is announced, reached and drawn as a declared red close', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _editorWithOneImage(tester);

      final control = _removeControl();
      expect(
        control,
        findsOneWidget,
        reason: 'every inline image owns exactly one remove control',
      );

      expectAnnounced(tester, control, 'Remove image');

      expectMinimumTarget(tester, control);
      final size = tester.getSize(control);
      expect(size.width, SynapseSizing.tapTargetMin);
      expect(size.height, SynapseSizing.tapTargetMin);
      expect(
        find.descendant(
          of: control,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is SizedBox &&
                widget.width == SynapseSizing.controlSm &&
                widget.height == SynapseSizing.controlSm,
          ),
        ),
        findsOneWidget,
        reason: 'the visible mark is the small circle inside the target',
      );

      final colors = Theme.of(tester.element(control))
          .extension<SynapseColors>()!;
      final fill = tester.widget<Material>(
        find.descendant(of: control, matching: find.byType(Material)).first,
      );
      expect(fill.color, colors.error);
      expect(
        fill.shape,
        isA<CircleBorder>(),
        reason: 'the control is circular, not a square tile',
      );
      final glyph = tester.widget<Icon>(
        find.descendant(of: control, matching: find.byType(Icon)),
      );
      expect(glyph.icon, LucideIcons.x);
      expect(glyph.color, colors.onError);
      expect(glyph.size, SynapseSizing.glyphSm);

      handle.dispose();
    });

    testWidgets('it sits on the picture and adds no layout space', (
      tester,
    ) async {
      await _editorWithOneImage(tester);

      final image = _inlineImages().first;
      final picture = find.descendant(
        of: image,
        matching: find.byType(ClipRRect),
      );
      final control = _removeControl();

      expect(
        tester.getSize(image),
        tester.getSize(picture),
        reason: 'the control added height to the image it is drawn over',
      );

      final pictureRect = tester.getRect(picture);
      final controlRect = tester.getRect(control);
      expect(controlRect.top, pictureRect.top);
      expect(controlRect.right, pictureRect.right);
    });
  });

  group('tapping the picture opens the full view', () {
    testWidgets('the image itself opens, and returning changes nothing', (
      tester,
    ) async {
      final (database, _) = await _editorWithOneImage(tester);
      final before = await _storedBody(database, 'probe');

      await tester.tap(_inlineImages().first);
      await tester.pumpAndSettle();

      expect(
        find.byType(InteractiveViewer),
        findsOneWidget,
        reason: 'the image itself was not opened, so this is not a full view',
      );
      expect(
        find.descendant(
          of: find.byType(InteractiveViewer),
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Close image'));
      await tester.pumpAndSettle();
      await _afterDebounce(tester);

      expect(
        _inlineImages(),
        findsOneWidget,
        reason: 'coming back from the full view lost the note\'s own image',
      );
      expect(
        await _storedBody(database, 'probe'),
        before,
        reason: 'looking at an image wrote to the note',
      );
    });

    testWidgets('the X wins the tap where it covers, so no view opens', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final (database, _) = await _editorWithOneImage(tester);

      await tester.tap(_removeControl());
      await tester.pump();
      await _afterDebounce(tester);

      expect(
        find.byType(InteractiveViewer),
        findsNothing,
        reason:
            'the tap on the X fell through to the picture underneath, which '
            'means the removal is not a usable gesture',
      );
      expect(
        _inlineImages(),
        findsNothing,
        reason: 'the X took the marker away rather than opening the view',
      );
      expect(_markerIds(await _storedBody(database, 'probe') ?? ''), isEmpty);
      handle.dispose();
    });
  });

  group('removing a marker edits the document and nothing else', () {
    testWidgets('the stored row returns to the bytes it had, byte for byte', (
      tester,
    ) async {
      final (database, id) = await _editorWithOneImage(tester);
      final rowsBefore = await database.attachmentCount();
      expect(rowsBefore, 1);

      await tester.tap(_removeControl());
      await tester.pump();
      await _afterDebounce(tester);

      final stored = await _storedBody(database, 'probe');
      expect(
        stored,
        _paragraphs,
        reason:
            'the marker went but the text before and after it did not survive: '
            'the stored row is "$stored"',
      );
      expect(
        _inlineImages(),
        findsNothing,
        reason: 'the removed marker is still drawn in the note',
      );

      expect(
        await database.attachmentCount(),
        rowsBefore,
        reason:
            'removing a marker changed the attachment table: it deleted a row '
            'something else could still be showing',
      );
      final row = await database.attachmentById(id);
      expect(
        row,
        isNotNull,
        reason: 'the attachment a surviving reference would need is gone',
      );
      expect(
        row!.byteLength,
        greaterThan(0),
        reason: 'the row survived but its bytes did not',
      );
    });

    testWidgets('a marker placed mid-sentence leaves no break behind', (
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
          offset: _startOf(controller.document.toPlainText(), 'flowerpot'),
        ),
        quill.ChangeSource.local,
      );
      await focusAndRaiseKeyboard(tester);
      await tester.tap(_imageKey());
      await tester.pump();
      await _afterDebounce(tester);
      final withMarker = await _storedBody(database, 'probe');
      expect(
        _markerIds(withMarker ?? ''),
        hasLength(1),
        reason: 'the mid-sentence insert did not reach the stored row',
      );

      await tester.tap(_removeControl());
      await tester.pump();
      await _afterDebounce(tester);

      expect(
        await _storedBody(database, 'probe'),
        _paragraphs,
        reason:
            'the sentence the marker split was left split after the marker '
            'went: the stored row is "${await _storedBody(database, 'probe')}"',
      );
    });

    test(
      'the bridge reports a marker it does not have, and changes nothing',
      () {
        final body = RichTextBody.fromSource(_paragraphs);
        addTearDown(body.dispose);

        expect(
          body.removeImageMarker('nope'),
          isFalse,
          reason: 'a removal that found nothing must say so rather than write',
        );
        expect(body.markdown(), _paragraphs);
      },
    );
  });

  group('the shared-asset case', () {
    testWidgets('one of two markers on one attachment goes, the other stays', (
      tester,
    ) async {
      final (database, id) = await _editorWithOneImage(tester);
      final controller = richBodyController(tester)!;

      insertImageMarker(controller, 0, id);
      await tester.pump();
      await _afterDebounce(tester);
      final twoMarkers = await _storedBody(database, 'probe');
      expect(
        _markerIds(twoMarkers ?? ''),
        [id, id],
        reason:
            'the shared-asset case needs two markers on one id before it can '
            'prove anything: the stored row is "$twoMarkers"',
      );
      final rowsBefore = await database.attachmentCount();
      expect(rowsBefore, 1);

      await tester.tap(_removeControl());
      await tester.pump();
      await _afterDebounce(tester);

      final stored = await _storedBody(database, 'probe');
      expect(
        _markerIds(stored ?? ''),
        [id],
        reason:
            'removing one marker took the other with it, or took the wrong '
            'one: the stored row is "$stored"',
      );
      expect(
        stored,
        'The basil on the windowsill is thriving.\n'
        '\n'
        'I moved it to the terracotta flowerpot.\n'
        '\n'
        '$_markerPrefix$id)\n'
        '\n'
        'The thermostat reads nineteen.\n',
        reason: 'the surviving marker is not the one the note kept',
      );
      expect(
        _inlineImages(),
        findsOneWidget,
        reason: 'the other place the image appears is now blank',
      );

      expect(
        await database.attachmentCount(),
        rowsBefore,
        reason:
            'removing one of two markers changed the attachment table: the '
            'image still referenced by the other marker lost its bytes',
      );
      final row = await database.attachmentById(id);
      expect(row, isNotNull);
      expect(
        row!.byteLength,
        greaterThan(0),
        reason: 'the row survived but its bytes did not',
      );
    });
  });

  group('undo', () {
    testWidgets('a removal is on the undo stack, and the note follows it', (
      tester,
    ) async {
      final (database, _) = await _editorWithOneImage(tester);
      final controller = richBodyController(tester)!;
      final withMarker = await _storedBody(database, 'probe');

      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)),
      );

      await tester.tap(_removeControl());
      await tester.pump();
      await _afterDebounce(tester);
      expect(await _storedBody(database, 'probe'), _paragraphs);

      expect(
        controller.hasUndo,
        isTrue,
        reason:
            'the removal is not on Quill\'s undo stack, so "undo" would be '
            'a control that does nothing',
      );
      controller.undo();
      await tester.pump();
      await _afterDebounce(tester);

      expect(
        await _storedBody(database, 'probe'),
        withMarker,
        reason:
            'undo restored the screen and not the note, which is storage '
            'disagreeing with the reader',
      );
      expect(
        _inlineImages(),
        findsOneWidget,
        reason: 'the marker came back to the note but not to the editor',
      );

      controller.redo();
      await tester.pump();
      await _afterDebounce(tester);
      expect(await _storedBody(database, 'probe'), _paragraphs);
    });
  });
}
