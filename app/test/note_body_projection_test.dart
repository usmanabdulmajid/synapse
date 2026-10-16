library;

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_quill/quill_delta.dart' show Delta;
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/note_body_projection.dart';

import 'notes_flow_test.dart' show editorBodyField, seedNote;
import 'support/note_body.dart';
import 'support/test_harness.dart';

const String _richBody =
    '# Temperatures\n'
    '\n'
    'Espresso tastes sour when the water is too cold.\n'
    '\n'
    '- dark roast at 93\n'
    '- light roast at 95\n'
    '\n'
    '1. weigh the beans\n'
    '2. weigh the shot\n';

const String _refusedBody = '```dart\nfinal x = 1;\n```\n';

const String _notRepresentableBody = '| a | b |\n| - | - |\n';

void main() {
  group('the bridge', () {
    test('a body nobody edited serialises back character for character', () {
      final body = RichTextBody.fromSource(_richBody);
      addTearDown(body.dispose);
      expect(body.markdown(), _richBody);
    });

    test('an edit to one block leaves the others verbatim', () {
      final body = RichTextBody.fromSource(_richBody);
      addTearDown(body.dispose);

      final index = body.controller.document.toPlainText().indexOf('Espresso');
      body.controller.replaceText(
        index,
        'Espresso tastes sour when the water is too cold.'.length,
        Delta()..insert('Espresso tastes sour when the water is cold.'),
        null,
      );
      final saved = body.markdown();
      expect(saved, contains('Espresso tastes sour when the water is cold.'));

      expect(saved, contains('# Temperatures'));
      expect(saved, contains('- dark roast at 93'));
      expect(saved, contains('1. weigh the beans'));
      expect(saved, contains('- light roast at 95'));
    });

    test(
      'a fenced block falls back to plain text rather than being rewritten',
      () {
        expect(EditorBody.open(_refusedBody), isA<PlainTextBody>());
      },
    );

    test('a body outside the projection falls back to plain text', () {
      expect(EditorBody.open(_notRepresentableBody), isA<PlainTextBody>());
    });

    test('a representable body opens richly', () {
      expect(EditorBody.open(_richBody), isA<RichTextBody>());
    });
  });

  group('the editor screen', () {
    testWidgets('a notRepresentable note opens in the plain-text field and is '
        'never rewritten', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'plain',
        title: 'Refused',
        body: _notRepresentableBody,
      );

      await pumpApp(tester, database, initialLocation: '/notes/plain');
      expect(editorBodyField(), findsOneWidget);

      expect(tester.widget(editorBodyField()), isA<TextField>());
      expect(find.byType(quill.QuillEditor), findsNothing);

      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      final stored = await database.noteById('plain');
      expect(
        stored?.body,
        _notRepresentableBody,
        reason: 'a fallback note must never be rewritten (D13)',
      );
    });

    testWidgets('a representable note opens in the rich editor', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'rich', title: 'Rich', body: _richBody);

      await pumpApp(tester, database, initialLocation: '/notes/rich');
      expect(editorBodyField(), findsOneWidget);
      expect(
        find.descendant(
          of: editorBodyField(),
          matching: find.byType(quill.QuillEditor),
        ),
        findsOneWidget,
      );

      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();
      final stored = await database.noteById('rich');
      expect(stored?.body, _richBody);
    });
  });

  group('a citation opening a note', () {
    testWidgets('highlights the cited span in the rich editor', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'cited', title: 'Cited', body: _richBody);

      final start = _richBody.indexOf('Espresso');
      final end = start + 'Espresso tastes sour'.length;
      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/cited?start=$start&end=$end',
      );

      final controller = richBodyController(tester);
      expect(
        controller,
        isNotNull,
        reason:
            'the cited note must open in the rich editor for this to mean '
            'anything',
      );
      expect(
        controller!.selection,
        TextSelection(baseOffset: start, extentOffset: end),
        reason:
            'the cited passage is not the selection, so nothing is '
            'highlighted for the reader who followed the citation',
      );
    });

    testWidgets('a note opened without a citation has no selection', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'plain', title: 'Plain', body: _richBody);

      await pumpApp(tester, database, initialLocation: '/notes/plain');

      final controller = richBodyController(tester);
      expect(controller, isNotNull);

      expect(controller!.selection.isCollapsed, isTrue);
    });
  });
}
