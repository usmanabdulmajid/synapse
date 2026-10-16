library;

import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/note_body_projection.dart';
import 'package:synapse_core/synapse_core.dart';

import 'notes_flow_test.dart' show richBodyController, seedNote;
import 'support/test_harness.dart';

const String _paragraphs =
    'The basil on the windowsill is thriving.\n'
    '\n'
    'I moved it to the terracotta flowerpot.\n'
    '\n'
    'The thermostat reads nineteen.\n';

const String _oneParagraph = 'The basil is thriving.\n';

const String _wrapped =
    'The basil on the windowsill is thriving.\n'
    'I moved it to the terracotta flowerpot.\n'
    '\n'
    'The thermostat reads nineteen.\n';

const String _markerA = '![image](synapse-attachment:aaaa)';
const String _markerB = '![image](synapse-attachment:bbbb)';

int _startOf(String plain, String line) {
  final at = plain.indexOf(line);
  if (at < 0) throw StateError('no line starting "$line"');
  return at;
}

void main() {
  group('an inserted marker is a block the note keeps', () {
    test('between two paragraphs, both unchanged', () {
      final body = RichTextBody.fromSource(_paragraphs);
      addTearDown(body.dispose);
      final plain = body.controller.document.toPlainText();

      // ignore: avoid_print
      print(
        'PLAIN="${plain.replaceAll('\n', r'\n')}" '
        'at=${_startOf(plain, 'The thermostat')}',
      );
      insertImageMarker(
        body.controller,
        _startOf(plain, 'The thermostat'),
        'aaaa',
      );
      expect(
        body.markdown(),
        'The basil on the windowsill is thriving.\n'
        '\n'
        'I moved it to the terracotta flowerpot.\n'
        '\n'
        '$_markerA\n'
        '\n'
        'The thermostat reads nineteen.\n',
        reason: 'the marker did not land on its own line in the gap',
      );
    });

    test('at the very start, with no blank line gained', () {
      final body = RichTextBody.fromSource(_paragraphs);
      addTearDown(body.dispose);
      final plain = body.controller.document.toPlainText();

      insertImageMarker(body.controller, _startOf(plain, 'The basil'), 'aaaa');

      expect(
        body.markdown(),
        '$_markerA\n'
        '\n'
        'The basil on the windowsill is thriving.\n'
        '\n'
        'I moved it to the terracotta flowerpot.\n'
        '\n'
        'The thermostat reads nineteen.\n',
      );
    });

    test('at the very end, on its own line after the last paragraph', () {
      final body = RichTextBody.fromSource(_oneParagraph);
      addTearDown(body.dispose);
      final plain = body.controller.document.toPlainText();

      insertImageMarker(
        body.controller,
        _startOf(plain, 'The basil') + 'The basil is thriving.'.length,
        'aaaa',
      );

      expect(
        body.markdown(),
        'The basil is thriving.\n'
        '$_markerA\n',
        reason: 'a marker at the end gained or lost a blank line',
      );
    });

    test('at the very start and the very end of one note, both in place', () {
      final body = RichTextBody.fromSource(_paragraphs);
      addTearDown(body.dispose);
      final plain = body.controller.document.toPlainText();

      insertImageMarker(
        body.controller,
        _startOf(plain, 'The basil') +
            'The basil on the windowsill is '
                    'thriving.'
                .length,
        'aaaa',
      );
      insertImageMarker(
        body.controller,
        body.controller.document.toPlainText().length,
        'bbbb',
      );

      expect(
        body.markdown(),
        'The basil on the windowsill is thriving.\n'
        '$_markerA\n'
        '\n'
        'I moved it to the terracotta flowerpot.\n'
        '\n'
        'The thermostat reads nineteen.\n'
        '$_markerB\n',
        reason: 'the marker after the words split the paragraph\'s line',
      );
    });

    test('twice in one note, in order', () {
      final body = RichTextBody.fromSource(_paragraphs);
      addTearDown(body.dispose);
      final plain = body.controller.document.toPlainText();

      insertImageMarker(body.controller, _startOf(plain, 'The basil'), 'aaaa');
      insertImageMarker(
        body.controller,
        _startOf(body.controller.document.toPlainText(), 'The thermostat'),
        'bbbb',
      );

      expect(
        body.markdown(),
        '$_markerA\n'
        '\n'
        'The basil on the windowsill is thriving.\n'
        '\n'
        'I moved it to the terracotta flowerpot.\n'
        '\n'
        '$_markerB\n'
        '\n'
        'The thermostat reads nineteen.\n',
        reason: 'two markers must keep their positions, not just their count',
      );
    });

    test('inside a hard-wrapped paragraph, between its own lines', () {
      final body = RichTextBody.fromSource(_wrapped);
      addTearDown(body.dispose);
      final plain = body.controller.document.toPlainText();

      insertImageMarker(body.controller, _startOf(plain, 'I moved it'), 'aaaa');

      expect(
        body.markdown(),
        'The basil on the windowsill is thriving.\n'
        '$_markerA\n'
        'I moved it to the terracotta flowerpot.\n'
        '\n'
        'The thermostat reads nineteen.\n',
      );
    });
  });

  group('a disagreement is represented, never dropped', () {
    test('the fallback writer spells an embed instead of losing it', () {
      final body = RichTextBody.fromSource('');
      addTearDown(body.dispose);

      insertImageMarker(body.controller, 0, 'aaaa');

      expect(
        body.markdown(),
        '$_markerA\n',
        reason:
            'the fallback lost the embed, which is the defect this ticket is '
            'about',
      );
    });

    test('a document line with no block is reported as unaccounted', () {
      final body = RichTextBody.fromSource(_oneParagraph);
      addTearDown(body.dispose);
      final blocks = MarkdownProjection.of(_oneParagraph).blocks;
      final plain = body.controller.document.toPlainText();
      insertImageMarker(body.controller, plain.indexOf('thriving'), 'aaaa');

      final lines = documentLines(body.controller.document);
      final decoded = decode(body.controller.document, blocks);
      expect(
        decoded.linesUsed,
        lines.length - 1,
        reason: 'every line but the terminator is accounted for',
      );
      expect(
        decoded.tokens
            .expand((token) => token.lines)
            .where((line) => line.isMarker)
            .map((line) => line.marker),
        <String>[_markerA],
        reason: 'the inserted marker is carried rather than skipped',
      );
    });
  });

  group('the editor screen writes it to the stored row', () {
    for (final (label, body, position, expected)
        in <(String, String, String, String)>[
          (
            'between two paragraphs',
            _paragraphs,
            'The thermostat',
            'The basil on the windowsill is thriving.\n'
                '\n'
                'I moved it to the terracotta flowerpot.\n'
                '\n'
                '$_markerA\n'
                '\n'
                'The thermostat reads nineteen.\n',
          ),
          (
            'at the very start',
            _paragraphs,
            'The basil',
            '$_markerA\n'
                '\n'
                'The basil on the windowsill is thriving.\n'
                '\n'
                'I moved it to the terracotta flowerpot.\n'
                '\n'
                'The thermostat reads nineteen.\n',
          ),
          (
            'at the very end',
            _oneParagraph,
            'The basil',
            'The basil is thriving.\n'
                '$_markerA\n',
          ),
        ]) {
      testWidgets('$label reaches the note after the debounce', (tester) async {
        final database = createTestDatabase();
        addTearDown(database.close);
        await seedNote(database, id: 'image', title: 'Image', body: body);
        await pumpApp(tester, database, initialLocation: '/notes/image');
        final controller = richBodyController(tester)!;
        final plain = controller.document.toPlainText();
        final at = position == 'The basil' && body == _oneParagraph
            ? plain.indexOf('The basil') + 'The basil is thriving.'.length
            : _startOf(plain, position);

        insertImageMarker(controller, at, 'aaaa');

        await tester.pump(const Duration(milliseconds: 700));
        await tester.pumpAndSettle();

        final stored = await database.noteById('image');
        expect(
          stored?.body,
          expected,
          reason: 'the stored row lost the marker or the text around it',
        );
      });
    }

    testWidgets('two markers reach the row in order', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'image', title: 'Image', body: _paragraphs);
      await pumpApp(tester, database, initialLocation: '/notes/image');
      final controller = richBodyController(tester)!;

      insertImageMarker(
        controller,
        _startOf(controller.document.toPlainText(), 'The basil'),
        'aaaa',
      );
      insertImageMarker(
        controller,
        _startOf(controller.document.toPlainText(), 'The thermostat'),
        'bbbb',
      );
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      final stored = await database.noteById('image');
      expect(
        stored?.body,
        '$_markerA\n'
        '\n'
        'The basil on the windowsill is thriving.\n'
        '\n'
        'I moved it to the terracotta flowerpot.\n'
        '\n'
        '$_markerB\n'
        '\n'
        'The thermostat reads nineteen.\n',
      );
    });

    testWidgets('a note with a marker opens again with it in place', (
      tester,
    ) async {
      final stored =
          'The basil on the windowsill is thriving.\n'
          '\n'
          '$_markerA\n'
          '\n'
          'The thermostat reads nineteen.\n';
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'image', title: 'Image', body: stored);
      await pumpApp(tester, database, initialLocation: '/notes/image');
      final controller = richBodyController(tester)!;

      final lines = documentLines(controller.document);

      expect(
        lines,
        hasLength(3),
        reason: 'the marker came back as an embed on the line it sits above',
      );
      expect(
        [
          for (final line in lines)
            for (final child in line.children)
              if (child is quill.Embed) '${child.value.data}',
        ],
        <String>['aaaa'],
        reason: 'the embed came back as an embed, not as text',
      );

      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();
      final row = await database.noteById('image');
      expect(row?.body, stored);
    });
  });
}
