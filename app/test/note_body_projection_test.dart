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

const String _markerA = '![image](synapse-attachment:aaaa)';
const String _markerB = '![image](synapse-attachment:bbbb)';

const String _probeBody =
    'The basil is thriving.\n'
    '\n'
    '$_markerA\n'
    '\n'
    'I moved it.\n';

String _quoteForProbe(String value) => '"${value.replaceAll('\n', r'\n')}"';

RichTextBody _reopened(String source) {
  final body = EditorBody.open(source);
  if (body is! RichTextBody) {
    fail(
      'this body must open richly for the reopened-note assertions to mean '
      'anything; it opened as ${body.runtimeType}',
    );
  }
  return body;
}

void main() {
  group('a note that holds a marker can still be edited', () {
    test('a keystroke on a reopened note does not throw', () {
      final body = _reopened(_probeBody);
      addTearDown(body.dispose);
      body.controller.document.insert(0, 'A');
      expect(
        body.controller.document.toPlainText(),
        'AThe basil is thriving.\n\ufffc\nI moved it.\n',
        reason: 'the marker is still on its own line with the words around it',
      );
    });

    test('the bridge document satisfies the invariant Quill asserts', () {
      final body = _reopened(_probeBody);
      addTearDown(body.dispose);
      final document = body.controller.document;
      expect(
        document.toDelta(),
        document.root.toDelta(),
        reason:
            'the delta the bridge built no longer matches the document model, '
            'so the first edit on this note throws',
      );
    });

    test('a marker inserted into a reopened note lands and round-trips', () {
      final body = _reopened(_probeBody);
      addTearDown(body.dispose);
      final controller = body.controller;
      insertImageMarker(
        controller,
        controller.document.toPlainText().length,
        'cccc',
      );
      expect(
        body.markdown(),
        'The basil is thriving.\n'
        '\n'
        '$_markerA\n'
        '\n'
        'I moved it.\n'
        '![image](synapse-attachment:cccc)\n',
        reason: 'the existing marker or the paragraph around it was lost',
      );
    });
  });

  group('a marker already in the stored body', () {
    test('the integrator probe is the identity', () {
      // ignore: avoid_print
      print('OPENED AS: ${EditorBody.open(_probeBody).runtimeType}');
      // ignore: avoid_print
      print('SOURCE  : ${_quoteForProbe(_probeBody)}');
      final body = _reopened(_probeBody);
      addTearDown(body.dispose);
      final saved = body.markdown();
      // ignore: avoid_print
      print('MARKDOWN: ${_quoteForProbe(saved)}');
      // ignore: avoid_print
      print('IDENTICAL: ${saved == _probeBody}');
      expect(saved, _probeBody);
    });

    final cases = <(String, String)>[
      ('between two paragraphs', _probeBody),
      ('at the very start', '$_markerA\n\n$_probeBody'),
      ('at the very end', 'The basil is thriving.\n$_markerA\n'),
      ('two markers in one note', '$_markerA\n\n$_probeBody$_markerB\n'),
      (
        'inside a hard-wrapped paragraph',
        'The basil is thriving.\n$_markerA\nI moved it.\n',
      ),
      (
        'beside inline spans',
        'A **bold** word and an *italic* one.\n'
            '$_markerA\n'
            'A `code` span too.\n',
      ),
    ];
    for (final (label, source) in cases) {
      test('$label survives reopen and save', () {
        final body = _reopened(source);
        addTearDown(body.dispose);
        final saved = body.markdown();
        // ignore: avoid_print
        print(
          'CASE $label\n  SOURCE  : ${_quoteForProbe(source)}\n'
          '  MARKDOWN: ${_quoteForProbe(saved)}\n'
          '  IDENTICAL: ${saved == source}',
        );
        expect(
          saved,
          source,
          reason:
              'a stored marker in "$label" must come back character for '
              'character, or reopening the note edits it',
        );
      });
    }
  });

  group('the editor screen', () {
    testWidgets('an edit-then-save keeps every paragraph and marker id', (
      tester,
    ) async {
      const source =
          'The basil is thriving.\n'
          '\n'
          '$_markerA\n'
          '\n'
          'I moved it.\n'
          '\n'
          '$_markerB\n'
          '\n'
          'The thermostat reads nineteen.\n';
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'reopened', title: 'Basil', body: source);
      await pumpApp(tester, database, initialLocation: '/notes/reopened');
      final controller = richBodyController(tester)!;

      controller.document.insert(0, 'A');
      controller.updateSelection(
        const TextSelection.collapsed(offset: 1),
        quill.ChangeSource.local,
      );

      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      final stored = await database.noteById('reopened');
      final body = stored?.body;
      // ignore: avoid_print
      print('STORED ROW: ${body == null ? 'null' : _quoteForProbe(body)}');
      expect(
        body,
        'AThe basil is thriving.\n'
        '\n'
        '$_markerA\n'
        '\n'
        'I moved it.\n'
        '\n'
        '$_markerB\n'
        '\n'
        'The thermostat reads nineteen.\n',
        reason:
            'the stored row lost a paragraph or a marker on an ordinary edit',
      );

      expect(
        RegExp(r'!\[image\]\(synapse-attachment:([^)]*)\)')
            .allMatches(body ?? '')
            .map((match) => match.group(1))
            .toList(),
        <String>['aaaa', 'bbbb'],
        reason: 'every marker id the note held must still be in the stored row',
      );
      for (final paragraph in const [
        'AThe basil is thriving.',
        'I moved it.',
        'The thermostat reads nineteen.',
      ]) {
        expect(
          body,
          contains(paragraph),
          reason: 'the paragraph "$paragraph" is gone from the stored row',
        );
      }
    });
  });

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
