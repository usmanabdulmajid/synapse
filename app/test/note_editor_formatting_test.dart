library;

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/note_body_projection.dart';

import 'notes_flow_test.dart' show editorBodyField, seedNote;
import 'note_editor_toolbar_test.dart' show focusAndRaiseKeyboard, toolbarKey;
import 'support/note_body.dart';
import 'support/test_harness.dart';

const String _inlineBody =
    'A **bold** word here.\n'
    '\n'
    'An *italic* word here.\n'
    '\n'
    'A `code` word here.\n'
    '\n'
    '## A heading\n';

const String _bodyAfterBold =
    'A **bold** word **here**.\n'
    '\n'
    'An *italic* word here.\n'
    '\n'
    'A `code` word here.\n'
    '\n'
    '## A heading\n';

TextSelection _select(quill.QuillController controller, String word, int nth) {
  final text = controller.document.toPlainText();
  var at = -1;
  for (var seen = 0; seen <= nth; seen++) {
    at = text.indexOf(word, at + 1);
    if (at < 0) {
      throw StateError('the document holds fewer than ${nth + 1} "$word"');
    }
  }
  return TextSelection(baseOffset: at, extentOffset: at + word.length);
}

void main() {
  group('the bridge carries inline spans both ways', () {
    test('an inline span opens as an attribute, not as literal markers', () {
      final body = RichTextBody.fromSource(_inlineBody);
      addTearDown(body.dispose);
      final delta = body.controller.document.toDelta().toJson();

      expect(
        delta.toString(),
        contains('bold: true'),
        reason: 'the document must style the run, not spell it',
      );
      expect(body.controller.document.toPlainText(), isNot(contains('**')));
      expect(body.controller.document.toPlainText(), isNot(contains('`')));
    });

    test('a body nobody edited serialises back character for character', () {
      final body = RichTextBody.fromSource(_inlineBody);
      addTearDown(body.dispose);

      expect(body.markdown(), _inlineBody);
    });

    test('editing one block keeps the inline markers on the lines nobody '
        'edited', () {
      final body = RichTextBody.fromSource(_inlineBody);
      addTearDown(body.dispose);
      final controller = body.controller;
      final selection = _select(controller, 'here', 0);
      controller.formatText(
        selection.start,
        selection.end - selection.start,
        quill.Attribute.bold,
      );
      final saved = body.markdown();
      expect(saved, _bodyAfterBold);

      expect(saved, contains('An *italic* word here.'));
      expect(saved, contains('A `code` word here.'));
      expect(saved, contains('## A heading'));
    });
  });

  group('the stored row, after the debounce', () {
    testWidgets('bolding a word stores the marker, and the next open still '
        'holds it', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'inline',
        title: 'Inline',
        body: _inlineBody,
      );
      await pumpApp(tester, database, initialLocation: '/notes/inline');
      expect(editorBodyField(), findsOneWidget);

      final controller = richBodyController(tester);
      expect(
        controller,
        isNotNull,
        reason: 'the probe note must open richly or this measures the fallback',
      );
      final selection = _select(controller!, 'here', 0);
      controller.formatText(
        selection.start,
        selection.end - selection.start,
        quill.Attribute.bold,
      );
      await tester.pump();

      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      final stored = await database.noteById('inline');
      expect(
        stored?.body,
        _bodyAfterBold,
        reason: 'the stored row is the evidence, not the widget',
      );

      final reopened = RichTextBody.fromSource(stored!.body);
      addTearDown(reopened.dispose);
      final attributes = reopened.controller.document.toDelta().toJson();
      expect(
        attributes.toString(),
        contains('bold: true'),
        reason: 'the saved row does not reopen with the bold attribute',
      );
    });

    testWidgets('formatting a word does not rewrite the blocks around it', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'inline',
        title: 'Inline',
        body: _inlineBody,
      );
      await pumpApp(tester, database, initialLocation: '/notes/inline');
      final controller = richBodyController(tester)!;
      final selection = _select(controller, 'here', 1);
      controller.formatText(
        selection.start,
        selection.end - selection.start,
        quill.Attribute.italic,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      final stored = await database.noteById('inline');
      expect(
        stored?.body,
        _inlineBody.replaceFirst(
          'An *italic* word here.',
          'An *italic* word *here*.',
        ),
        reason:
            'the heading is a block attribute and the emphasis is an inline '
            'one; an edit to one must rewrite neither the other blocks nor '
            'their own markers',
      );
    });
  });

  group('the More menu', () {
    testWidgets('opens from the toolbar key, loses no character, and closes '
        'without running anything', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'menu', title: 'Menu', body: _inlineBody);
      await pumpApp(tester, database, initialLocation: '/notes/menu');
      final controller = richBodyController(tester)!;
      final before = controller.document.toPlainText();

      await focusAndRaiseKeyboard(tester);
      await tester.tap(toolbarKey('More formatting'));
      await tester.pumpAndSettle();

      for (final command in const [
        'Bold',
        'Italic',
        'Code',
        'Heading',
        'Bulleted list',
        'Numbered list',
      ]) {
        expect(find.text(command), findsOneWidget);
      }
      expect(
        controller.document.toPlainText(),
        before,
        reason: 'opening the menu changed a character of the note',
      );

      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();
      final stored = await database.noteById('menu');
      expect(stored?.body, _inlineBody);
    });

    testWidgets('a command runs against the selection that was there, and the '
        'selection survives it', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'menu', title: 'Menu', body: _inlineBody);
      await pumpApp(tester, database, initialLocation: '/notes/menu');
      final controller = richBodyController(tester)!;
      final selection = _select(controller, 'here', 0);
      controller.updateSelection(selection, quill.ChangeSource.local);
      await tester.pump();

      await focusAndRaiseKeyboard(tester);
      await tester.tap(toolbarKey('More formatting'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bold'));
      await tester.pumpAndSettle();

      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();
      final stored = await database.noteById('menu');
      expect(stored?.body, _bodyAfterBold);

      final after = controller.selection;
      final text = controller.document.toPlainText();
      expect(
        text.substring(after.start, after.end),
        'here',
        reason: 'the command moved the editing context',
      );
    });

    for (final (label, expected) in const [
      ('Bulleted list', '- milk\n'),
      ('Numbered list', '1. milk\n'),
      ('Heading', '## milk\n'),
    ]) {
      testWidgets('$label writes its marker to the stored row', (tester) async {
        final database = createTestDatabase();
        addTearDown(database.close);
        await seedNote(database, id: 'menu', title: 'Menu', body: 'milk\n');
        await pumpApp(tester, database, initialLocation: '/notes/menu');
        final controller = richBodyController(tester)!;
        controller.updateSelection(
          const TextSelection.collapsed(offset: 0),
          quill.ChangeSource.local,
        );
        await tester.pump();

        await focusAndRaiseKeyboard(tester);
        await tester.tap(toolbarKey('More formatting'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 700));
        await tester.pumpAndSettle();

        final stored = await database.noteById('menu');
        expect(
          stored?.body,
          expected,
          reason: 'the $label command did not reach the stored row',
        );
      });
    }
  });
}
