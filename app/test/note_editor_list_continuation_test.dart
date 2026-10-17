library;

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/note_body_projection.dart';
import 'package:synapse_core/synapse_core.dart';

import 'note_editor_toolbar_test.dart'
    show focusAndRaiseKeyboard, keyActive, openNote, toolbarKey;
import 'notes_flow_test.dart' show richBodyController, seedNote;
import 'support/note_body.dart';
import 'support/test_harness.dart';

String? listOf(quill.QuillController controller, int index) => documentLines(
  controller.document,
)[index].style.toJson()?[quill.Attribute.list.key]?.toString();

List<quill.Line> linesOf(quill.QuillController controller) =>
    documentLines(controller.document);

Future<void> tapKey(WidgetTester tester, String name) async {
  await tester.tap(toolbarKey(name));
  await tester.pump();
}

Future<void> pressEnter(WidgetTester tester) async {
  final controller = richBodyController(tester)!;
  final selection = controller.selection;
  final text = controller.plainTextEditingValue.text;
  final entered = text.replaceRange(selection.start, selection.end, '\n');
  tester.testTextInput.updateEditingValue(
    TextEditingValue(
      text: entered,
      selection: TextSelection.collapsed(offset: selection.start + 1),
    ),
  );
  await tester.pump();
}

Future<void> typeAtCaret(WidgetTester tester, String text) async {
  final controller = richBodyController(tester)!;
  final selection = controller.selection;
  controller.replaceText(
    selection.start,
    selection.end - selection.start,
    text,
    TextSelection.collapsed(offset: selection.start + text.length),
  );
  await tester.pump();
}

Future<quill.QuillController> caretOnFirstLine(WidgetTester tester) async {
  await focusAndRaiseKeyboard(tester);
  final controller = richBodyController(tester)!;
  final line = linesOf(controller).first;
  controller.updateSelection(
    TextSelection.collapsed(offset: line.documentOffset + line.length - 1),
    quill.ChangeSource.local,
  );
  await tester.pump();
  return controller;
}

void main() {
  group('creating a list writes structure, not characters', () {
    testWidgets('the Bulleted list key sets the line attribute', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await openNote(tester, database, id: 'create-bullet', body: 'milk\n');
      final controller = await caretOnFirstLine(tester);
      expect(listOf(controller, 0), isNull, reason: 'nothing is listed yet');
      final caret = controller.selection.start;

      await tapKey(tester, 'Bulleted list');

      expect(
        listOf(controller, 0),
        'bullet',
        reason:
            'the key must set the representation a reopened note already has',
      );
      expect(
        controller.document.toPlainText(),
        'milk\n',
        reason: 'the command must insert no marker text at all',
      );
      expect(keyActive(tester, 'Bulleted list'), isTrue);
      expect(
        controller.selection.start,
        caret,
        reason: 'an attribute change moves no character, so the caret stays',
      );
    });

    testWidgets('the Numbered list key sets the line attribute', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await openNote(tester, database, id: 'create-number', body: 'milk\n');
      final controller = await caretOnFirstLine(tester);

      await tapKey(tester, 'Numbered list');

      expect(listOf(controller, 0), 'ordered');
      expect(
        controller.document.toPlainText(),
        'milk\n',
        reason: 'not `1. milk`: the number is the structure, not characters',
      );
      expect(keyActive(tester, 'Numbered list'), isTrue);
    });

    testWidgets('a second press clears the attribute it set', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await openNote(tester, database, id: 'create-toggle', body: 'milk\n');
      final controller = await caretOnFirstLine(tester);

      await tapKey(tester, 'Bulleted list');
      expect(listOf(controller, 0), 'bullet');

      await tapKey(tester, 'Bulleted list');
      expect(
        listOf(controller, 0),
        isNull,
        reason: 'the second press removes the list, through 0083\'s path',
      );
      expect(controller.document.toPlainText(), 'milk\n');
      expect(keyActive(tester, 'Bulleted list'), isFalse);
    });

    testWidgets('the first list of a blank note is an attribute too', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await openNote(tester, database, id: 'create-blank', body: '\n');
      final controller = await caretOnFirstLine(tester);

      await tapKey(tester, 'Bulleted list');

      expect(listOf(controller, 0), 'bullet');
      expect(
        controller.document.toPlainText(),
        '\n',
        reason: 'a blank line stays blank; the bullet is the attribute',
      );
      expect(keyActive(tester, 'Bulleted list'), isTrue);
    });
  });

  group('Enter continues the list', () {
    testWidgets('a bullet makes another bullet, with the caret inside it', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await openNote(tester, database, id: 'enter-bullet', body: '- milk\n');
      final controller = await caretOnFirstLine(tester);
      expect(listOf(controller, 0), 'bullet');

      await pressEnter(tester);

      expect(
        linesOf(controller),
        hasLength(2),
        reason: 'Enter split the line; it did not insert marker text',
      );
      expect(listOf(controller, 1), 'bullet');
      expect(controller.document.toPlainText(), 'milk\n\n');
      expect(
        controller.selection.start,
        5,
        reason: 'the caret is inside the new, empty item',
      );

      await typeAtCaret(tester, 'eggs');
      expect(controller.document.toPlainText(), 'milk\neggs\n');
      expect(listOf(controller, 1), 'bullet');
    });

    testWidgets('a number makes the next number', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await openNote(tester, database, id: 'enter-number', body: '1. milk\n');
      final controller = await caretOnFirstLine(tester);
      expect(listOf(controller, 0), 'ordered');

      await pressEnter(tester);

      expect(linesOf(controller), hasLength(2));
      expect(listOf(controller, 1), 'ordered');
      expect(controller.document.toPlainText(), 'milk\n\n');
      expect(controller.selection.start, 5);

      await typeAtCaret(tester, 'eggs');
      expect(controller.document.toPlainText(), 'milk\neggs\n');
      expect(listOf(controller, 1), 'ordered');
    });

    testWidgets('three items number 1, 2, 3 from the structure', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await openNote(tester, database, id: 'three', body: '1. milk\n');
      final controller = await caretOnFirstLine(tester);

      await pressEnter(tester);
      await typeAtCaret(tester, 'eggs');
      await pressEnter(tester);
      await typeAtCaret(tester, 'bread');

      expect(linesOf(controller), hasLength(3));
      for (var index = 0; index < 3; index++) {
        expect(
          listOf(controller, index),
          'ordered',
          reason: 'line $index must be part of the ordered structure',
        );
      }

      expect(controller.document.toPlainText(), 'milk\neggs\nbread\n');
      expect(
        RegExp(r'\d').hasMatch(controller.document.toPlainText()),
        isFalse,
      );

      for (final painted in const ['1.', '2.', '3.']) {
        expect(
          find.descendant(of: editorBodyField(), matching: find.text(painted)),
          findsOneWidget,
          reason: 'the structure must paint item "$painted"',
        );
      }
    });

    testWidgets('an earlier item is renumbered without rewriting text', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await openNote(
        tester,
        database,
        id: 'renumber',
        body: '1. milk\n2. eggs\n3. bread\n',
      );
      final controller = richBodyController(tester)!;

      await focusAndRaiseKeyboard(tester);
      final first = linesOf(controller).first;
      controller.updateSelection(
        TextSelection.collapsed(
          offset: first.documentOffset + first.length - 1,
        ),
        quill.ChangeSource.local,
      );
      await tester.pump();
      expect(
        [for (var index = 0; index < 3; index++) listOf(controller, index)],
        ['ordered', 'ordered', 'ordered'],
      );

      await pressEnter(tester);
      await typeAtCaret(tester, 'the new item');

      final document = controller.document.toPlainText();
      expect(
        document,
        'milk\nthe new item\neggs\nbread\n',
        reason: 'only the new words are written; the others are untouched',
      );
      expect(
        RegExp(r'\d').hasMatch(document),
        isFalse,
        reason: 'no item\'s number is stored as characters',
      );
      for (var index = 0; index < 4; index++) {
        expect(listOf(controller, index), 'ordered');
      }
      for (final painted in const ['1.', '2.', '3.', '4.']) {
        expect(
          find.descendant(of: editorBodyField(), matching: find.text(painted)),
          findsOneWidget,
          reason: 'the earlier items must have been renumbered to "$painted"',
        );
      }
    });

    testWidgets('Enter on an empty item leaves the list', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await openNote(tester, database, id: 'exit', body: '- milk\n');
      final controller = await caretOnFirstLine(tester);

      await pressEnter(tester);
      expect(linesOf(controller), hasLength(2));
      expect(
        controller.selection.start,
        5,
        reason: 'the new item is empty and the caret is in it',
      );
      expect(listOf(controller, 1), 'bullet');

      await pressEnter(tester);

      expect(
        controller.document.toPlainText(),
        'milk\n\n',
        reason: 'no endless empty items: the second line is a paragraph',
      );
      expect(listOf(controller, 0), 'bullet');
      expect(
        listOf(controller, 1),
        isNull,
        reason: 'the empty line the reader pressed Enter on left the list',
      );

      await typeAtCaret(tester, 'plain');
      expect(controller.document.toPlainText(), 'milk\nplain\n');
      expect(listOf(controller, 1), isNull);
    });
  });

  group('continuation leaves everything else alone', () {
    testWidgets('bold and the paragraph after the list survive', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await openNote(
        tester,
        database,
        id: 'around',
        body: '1. **bold** first\n2. second\n\nTail paragraph.\n',
      );
      final controller = richBodyController(tester)!;
      await focusAndRaiseKeyboard(tester);
      final second = linesOf(controller)[1];
      controller.updateSelection(
        TextSelection.collapsed(
          offset: second.documentOffset + second.length - 1,
        ),
        quill.ChangeSource.local,
      );
      await tester.pump();

      await pressEnter(tester);

      expect(
        markdownInline(linesOf(controller)[0]),
        '**bold** first',
        reason: 'the inline formatting above the new item must not move',
      );

      final lines = linesOf(controller);
      final tailIndex = lines.indexWhere(
        (line) => line.toPlainText().contains('Tail'),
      );
      expect(tailIndex, isNot(-1));
      expect(lines[tailIndex].toPlainText(), 'Tail paragraph.\n');
      expect(listOf(controller, tailIndex), isNull);

      expect(lines[2].toPlainText(), '\n');
      expect(listOf(controller, 2), 'ordered');
    });

    test('the image marker and the text around it survive at the bridge', () {
      const source =
          '- **bold** item\n\n'
          '![image](synapse-attachment:probe)\n\n'
          'Tail paragraph.\n';
      final body = RichTextBody.fromSource(source);
      addTearDown(body.dispose);
      final controller = body.controller;
      final first = documentLines(controller.document).first;
      final end = first.documentOffset + first.length - 1;
      controller.updateSelection(
        TextSelection.collapsed(offset: end),
        quill.ChangeSource.local,
      );

      controller.replaceText(
        end,
        0,
        '\n',
        TextSelection.collapsed(offset: end + 1),
      );

      final written = body.markdown();
      expect(
        written,
        contains('![image](synapse-attachment:probe)'),
        reason: 'the embed must still be a line of the note',
      );
      expect(written, contains('Tail paragraph.'));
      expect(written, contains('**bold** item'));

      final lines = documentLines(controller.document);
      expect(lines[1].toPlainText(), '\n');
      expect(listKindOf(lines[1]), 'bullet');
    });
  });

  group('the stored note keeps its shape', () {
    testWidgets('a bullet created from the key saves as `- item`', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await openNote(tester, database, id: 'save-bullet', body: 'milk\n');
      final controller = await caretOnFirstLine(tester);

      await tapKey(tester, 'Bulleted list');
      await pressEnter(tester);
      await typeAtCaret(tester, 'eggs');
      expect(controller.document.toPlainText(), 'milk\neggs\n');

      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      final body = (await database.noteById('save-bullet'))?.body;
      expect(
        body,
        '- milk\n- eggs\n',
        reason: 'the stored row still carries the list as its Markdown marker',
      );
      final reopened = MarkdownProjection.of(body!);
      expect(reopened.blocks[0].kind, 'bullet');
      expect(reopened.blocks[1].kind, 'bullet');
    });

    testWidgets('a number created from the key saves as `1. item`', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await openNote(tester, database, id: 'save-number', body: 'milk\n');
      await caretOnFirstLine(tester);

      await tapKey(tester, 'Numbered list');
      await pressEnter(tester);
      await typeAtCaret(tester, 'eggs');

      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      final body = (await database.noteById('save-number'))?.body;
      expect(body, '1. milk\n2. eggs\n');
      final reopened = MarkdownProjection.of(body!);
      expect(reopened.blocks[0].kind, 'ordered');
      expect(reopened.blocks[1].kind, 'ordered');
      expect(reopened.blocks[1].orderedNumber, 2);
    });

    testWidgets('an unedited list note is not rewritten by a save', (
      tester,
    ) async {
      const stored = '1. first\n2. second\n\nA paragraph.\n';
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'clean', title: 'Clean', body: stored);
      await pumpApp(tester, database, initialLocation: '/notes/clean');
      final controller = richBodyController(tester)!;

      controller.replaceText(25, 0, '!', null);
      controller.replaceText(25, 1, '', null);
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      expect((await database.noteById('clean'))?.body, stored);
    });

    testWidgets('a list on the second line of a wrapped paragraph stays '
        'on that line', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await openNote(
        tester,
        database,
        id: 'wrapped',
        body: 'First line.\nSecond line.\n',
      );
      final controller = richBodyController(tester)!;
      await focusAndRaiseKeyboard(tester);
      final second = linesOf(controller)[1];
      controller.updateSelection(
        TextSelection.collapsed(
          offset: second.documentOffset + second.length - 1,
        ),
        quill.ChangeSource.local,
      );
      await tester.pump();

      await tapKey(tester, 'Bulleted list');
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      expect(
        (await database.noteById('wrapped'))?.body,
        'First line.\n- Second line.\n',
        reason: 'the marker belongs on the line the reader listed',
      );
    });

    testWidgets('a number on the second line of a wrapped paragraph', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await openNote(
        tester,
        database,
        id: 'wrapped-number',
        body: 'First line.\nSecond line.\n',
      );
      final controller = richBodyController(tester)!;
      await focusAndRaiseKeyboard(tester);
      final second = linesOf(controller)[1];
      controller.updateSelection(
        TextSelection.collapsed(
          offset: second.documentOffset + second.length - 1,
        ),
        quill.ChangeSource.local,
      );
      await tester.pump();

      await tapKey(tester, 'Numbered list');
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      expect(
        (await database.noteById('wrapped-number'))?.body,
        'First line.\n1. Second line.\n',
      );
    });

    testWidgets('the note that was written reopens as the same list', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'reopen',
        title: 'Reopen',
        body: '- milk\n- eggs\n',
      );
      await pumpApp(tester, database, initialLocation: '/notes/reopen');
      final controller = richBodyController(tester)!;

      expect(linesOf(controller), hasLength(2));
      expect(listOf(controller, 0), 'bullet');
      expect(listOf(controller, 1), 'bullet');
      expect(controller.document.toPlainText(), 'milk\neggs\n');

      await focusAndRaiseKeyboard(tester);
      expect(keyActive(tester, 'Bulleted list'), isTrue);
    });

    test('a reopened bullet continues, in the model itself', () {
      final body = RichTextBody.fromSource('- milk\n');
      addTearDown(body.dispose);
      final controller = body.controller;
      controller.updateSelection(
        const TextSelection.collapsed(offset: 4),
        quill.ChangeSource.local,
      );

      controller.replaceText(
        4,
        0,
        '\n',
        const TextSelection.collapsed(offset: 5),
      );

      final lines = documentLines(controller.document);
      expect(lines, hasLength(2));
      expect(
        lines[1].style.toJson()?[quill.Attribute.list.key]?.toString(),
        'bullet',
      );
      expect(controller.selection.start, 5);
    });
  });
}
