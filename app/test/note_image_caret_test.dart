library;

import 'package:flutter/services.dart' show TextSelection;
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/note_body_projection.dart';
import 'package:synapse_app/domain/attachment_picker.dart';

import 'note_editor_keyboard_inset_test.dart'
    show caretRect, pagePosition, usePhoneScreen;
import 'note_editor_toolbar_test.dart' show focusAndRaiseKeyboard, toolbar;
import 'notes_flow_test.dart' show richBodyController, seedNote;
import 'support/fake_image_picker.dart';
import 'support/image_bytes.dart';
import 'support/test_harness.dart';

const String _paragraphs =
    'The basil on the windowsill is thriving.\n'
    '\n'
    'I moved it to the terracotta flowerpot.\n'
    '\n'
    'The thermostat reads nineteen.';

const String _oneParagraph = 'The basil is thriving.';

const String _markerA = '![image](synapse-attachment:aaaa)';

quill.Line _markerLine(quill.Document document, String id) =>
    documentLines(document).firstWhere(
      (line) => line.children.any(
        (child) => child is quill.Embed && '${child.value.data}' == id,
      ),
      orElse: () => throw StateError('no line holds the marker $id'),
    );

int _lineBelow(quill.Document document, String id) {
  final lines = documentLines(document);
  final index = lines.indexOf(_markerLine(document, id));
  if (index < 0 || index + 1 >= lines.length) {
    throw StateError('no line below the marker');
  }
  return lines[index + 1].documentOffset;
}

quill.Line _lineAt(quill.Document document, int offset) =>
    documentLines(document).firstWhere(
      (line) =>
          line.documentOffset <= offset &&
          offset < line.documentOffset + line.length,
    );

const double _visibleBottom = 780 - 300;

void main() {
  group('the document puts the caret on the line below the marker', () {
    test('at the start, the text below begins where the embed ends', () {
      final body = RichTextBody.fromSource(_paragraphs);
      addTearDown(body.dispose);
      final document = body.controller.document;

      final selection = insertImageMarker(body.controller, 0, 'aaaa');

      final marker = _markerLine(document, 'aaaa');
      final embed = marker.children.firstWhere(
        (child) => child is quill.Embed,
      ) as quill.Embed;
      expect(
        selection.extentOffset,
        marker.documentOffset + embed.length,
        reason: 'the caret must be where the paragraph below the image begins',
      );
      expect(
        document.toPlainText()[selection.extentOffset],
        'T',
        reason:
            'the first character below the marker is the paragraph\'s first',
      );

      final typedAt = selection.extentOffset;
      document.insert(typedAt, 'X');
      expect(
        _lineAt(document, typedAt).toPlainText(),
        contains('XThe basil on the windowsill'),
        reason: 'typing at the caret must land at the start of that text',
      );
    });

    test('inside a line, the marker gets a terminator before the caret', () {
      final body = RichTextBody.fromSource(_paragraphs);
      addTearDown(body.dispose);
      final document = body.controller.document;
      final plain = document.toPlainText();
      final at = plain.indexOf('thriving');

      final selection = insertImageMarker(body.controller, at, 'aaaa');

      final marker = _markerLine(document, 'aaaa');
      final embed = marker.children.firstWhere(
        (child) => child is quill.Embed,
      ) as quill.Embed;
      final markerStart = marker.documentOffset;
      expect(
        selection.extentOffset,
        _lineBelow(document, 'aaaa'),
        reason: 'the caret must be at the start of the line after the marker',
      );
      expect(
        selection.extentOffset,
        greaterThan(markerStart + embed.length),
        reason: 'the caret must not be on the marker\'s own line',
      );
      expect(
        selection.extentOffset,
        lessThan(document.length),
        reason: 'the caret must not be past the document',
      );

      final typedAt = selection.extentOffset;
      document.insert(typedAt, 'X');
      expect(
        _lineAt(document, typedAt).toPlainText(),
        startsWith('Xthriving'),
        reason: 'the text after the marker is where the split line continues',
      );
      expect(
        document.toPlainText(),
        contains('The basil on the windowsill is '),
        reason: 'the text after the insertion point is not rewritten',
      );
    });

    test('at the very end, the trailing line is created for the caret', () {
      final body = RichTextBody.fromSource(_oneParagraph);
      addTearDown(body.dispose);
      final document = body.controller.document;
      final plain = document.toPlainText();
      final at =
          plain.indexOf('The basil is thriving.') +
          'The basil is thriving.'.length;

      final selection = insertImageMarker(body.controller, at, 'aaaa');

      final marker = _markerLine(document, 'aaaa');
      expect(
        marker.documentOffset + marker.length,
        lessThan(document.length),
        reason: 'a line below the marker must exist',
      );
      expect(
        selection.extentOffset,
        _lineBelow(document, 'aaaa'),
        reason: 'the caret must be on the line that was created',
      );
      expect(
        selection.extentOffset,
        document.length - 1,
        reason: 'the caret is the last valid position, not past the document',
      );

      final typedAt = selection.extentOffset;
      document.insert(typedAt, 'X');
      expect(
        _lineAt(document, typedAt).toPlainText(),
        'X\n',
        reason: 'typing lands on the empty line below the marker',
      );
      expect(
        document.toPlainText(),
        startsWith('The basil is thriving.\uFFFC\nX\n'),
        reason: 'nothing above the marker was rewritten',
      );
    });

    test('twice in a row from the returned caret, without a jump', () {
      final body = RichTextBody.fromSource(_paragraphs);
      addTearDown(body.dispose);
      final document = body.controller.document;

      final first = insertImageMarker(body.controller, 0, 'aaaa');

      final second = insertImageMarker(
        body.controller,
        first.extentOffset,
        'bbbb',
      );

      final lines = documentLines(document);
      final aLine = _markerLine(document, 'aaaa');
      final bLine = _markerLine(document, 'bbbb');
      expect(aLine.documentOffset, lessThan(bLine.documentOffset));
      expect(
        lines.where((line) => line.hasEmbed).length,
        2,
        reason: 'two markers must both still be in the document',
      );
      expect(
        second.extentOffset,
        bLine.documentOffset + bLine.length,
        reason: 'the caret is on the line after the second marker',
      );
      expect(
        second.extentOffset,
        lessThan(document.length),
        reason: 'the caret is still a valid document offset',
      );
      final typedAt = second.extentOffset;
      document.insert(typedAt, 'X');
      expect(
        _lineAt(document, typedAt).toPlainText(),
        startsWith('XThe basil'),
      );
    });

    test('twice in a row at the end, on separate lines', () {
      final body = RichTextBody.fromSource(_oneParagraph);
      addTearDown(body.dispose);
      final document = body.controller.document;
      final end = document.toPlainText().length - 1;

      final first = insertImageMarker(body.controller, end, 'aaaa');
      final second = insertImageMarker(
        body.controller,
        first.extentOffset,
        'bbbb',
      );

      final aLine = _markerLine(document, 'aaaa');
      final bLine = _markerLine(document, 'bbbb');
      expect(aLine.documentOffset, lessThan(bLine.documentOffset));
      expect(
        second.extentOffset,
        bLine.documentOffset + bLine.length,
        reason: 'the caret is on the line after the second marker',
      );
      expect(second.extentOffset, lessThan(document.length));
      final typedAt = second.extentOffset;
      document.insert(typedAt, 'X');
      expect(_lineAt(document, typedAt).toPlainText(), 'X\n');
    });
  });

  group('the editor screen saves what is typed below the marker', () {
    for (final (label, body, position, expected)
        in <(String, String, int, String)>[
          (
            'at the start',
            _paragraphs,
            0,
            '$_markerA\n'
                '\n'
                'XThe basil on the windowsill is thriving.\n'
                '\n'
                'I moved it to the terracotta flowerpot.\n'
                '\n'
                'The thermostat reads nineteen.',
          ),
          (
            'inside a line',
            _paragraphs,
            _paragraphs.indexOf('thriving'),
            'The basil on the windowsill is \n'
                '$_markerA\n'
                'Xthriving.\n'
                'I moved it to the terracotta flowerpot.\n'
                'The thermostat reads nineteen.\n',
          ),
          (
            'at the very end',
            _oneParagraph,
            _oneParagraph.length,
            'The basil is thriving.\n'
                '$_markerA\n'
                'X\n',
          ),
        ]) {
      testWidgets('$label: typing reaches the row after the debounce', (
        tester,
      ) async {
        final database = createTestDatabase();
        addTearDown(database.close);
        await seedNote(database, id: 'image', title: 'Image', body: body);
        await pumpApp(tester, database, initialLocation: '/notes/image');
        final controller = richBodyController(tester)!;

        final selection = insertImageMarker(controller, position, 'aaaa');
        controller.replaceText(selection.extentOffset, 0, 'X', selection);
        await tester.pump(const Duration(milliseconds: 700));
        await tester.pumpAndSettle();

        final stored = await database.noteById('image');
        expect(
          stored?.body,
          expected,
          reason:
              'typing at the caret did not reach the stored row below the '
              'marker',
        );
      });
    }
  });

  group('the editor reveals the caret through its own mechanism', () {
    testWidgets('an insertion at the end of a long note stays visible', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final body = List.generate(
        40,
        (i) => 'Line ${i + 1} of a note that is far too long to fit.',
      ).join('\n');
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'long', title: 'Long', body: body);
      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/long',
        imagePicker: FakeImagePicker(ImagePickResult.picked(tinyPng())),
      );
      final controller = richBodyController(tester)!;
      controller.updateSelection(
        TextSelection.collapsed(offset: controller.document.length - 1),
        quill.ChangeSource.local,
      );
      await focusAndRaiseKeyboard(tester);

      await tester.tap(
        find.descendant(of: toolbar(), matching: find.byTooltip('Image')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      final selection = controller.selection;
      expect(
        selection.extentOffset,
        lessThan(controller.document.length),
        reason: 'the caret must remain a valid document offset',
      );
      final caret = caretRect(tester);
      expect(
        caret.bottom,
        lessThanOrEqualTo(_visibleBottom),
        reason:
            'the caret ends at ${caret.bottom} and the keyboard starts at '
            '$_visibleBottom',
      );
      expect(
        pagePosition(tester).pixels,
        greaterThan(0),
        reason: 'the page had to move to bring the new line above the keyboard',
      );
    });
  });
}
