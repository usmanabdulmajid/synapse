library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/note_body_projection.dart';

import 'notes_flow_test.dart' show richBodyController, seedNote;
import 'support/test_harness.dart';

const String _paragraphs =
    'The basil on the windowsill is thriving.\n'
    '\n'
    'I moved it to the terracotta flowerpot.\n'
    '\n'
    'The thermostat reads nineteen.\n';

const String _mixed =
    '# Shopping\n'
    '\n'
    '- [ ] milk\n'
    '- [x] basil\n'
    '\n'
    '1. flowerpots\n'
    '2. soil\n'
    '\n'
    'The basil on the windowsill is thriving.\n'
    '\n'
    'I moved it to the terracotta flowerpot.\n';

const String _markerA = '![image](synapse-attachment:aaaa)';
const String _markerB = '![image](synapse-attachment:bbbb)';

String _escaped(String text) => text.replaceAll('\n', r'\n');

String _midLine(String body, int at, String marker) =>
    body.replaceRange(at, at, '\n$marker\n');

String _boundary(String body, int at, String marker) =>
    body.replaceRange(at, at, '$marker\n\n');

String _end(String body, String marker) => '$body$marker\n';

void main() {
  group('the stored row gains the marker line and nothing else', () {
    for (final (label, documentOffset, expected, inserted)
        in <
          (
            String,
            int Function(String plain),
            String Function(String, String),
            String Function(String, String),
          )
        >[
          (
            'at the very start',
            (plain) => 0,
            (body, marker) => _boundary(body, 0, marker),
            (body, marker) => '$marker\n\n',
          ),
          (
            'mid-line, in the middle paragraph',
            (plain) => plain.indexOf('terracotta'),
            (body, marker) =>
                _midLine(body, body.indexOf('terracotta'), marker),
            (body, marker) => '\n$marker\n',
          ),
          (
            'at a paragraph boundary',
            (plain) => plain.indexOf('The thermostat'),
            (body, marker) =>
                _boundary(body, body.indexOf('The thermostat'), marker),
            (body, marker) => '$marker\n\n',
          ),
          (
            'at the very end',
            (plain) => plain.length,
            (body, marker) => _end(body, marker),
            (body, marker) => '$marker\n',
          ),
        ]) {
      testWidgets(label, (tester) async {
        final database = createTestDatabase();
        addTearDown(database.close);
        await seedNote(
          database,
          id: 'image',
          title: 'Image',
          body: _paragraphs,
        );
        await pumpApp(tester, database, initialLocation: '/notes/image');
        final controller = richBodyController(tester)!;
        final plain = controller.document.toPlainText();

        insertImageMarker(controller, documentOffset(plain), 'aaaa');
        await tester.pump(const Duration(milliseconds: 700));
        await tester.pumpAndSettle();

        final stored = (await database.noteById('image'))!.body;
        // ignore: avoid_print
        print(
          'CASE $label\n  BEFORE="${_escaped(_paragraphs)}"'
          '\n  AFTER ="${_escaped(stored)}"',
        );
        expect(
          stored,
          expected(_paragraphs, _markerA),
          reason:
              'the row is not the stored body with the marker line added: '
              'spacing around the marker (or after it) moved',
        );

        expect(
          stored.replaceFirst(inserted(_paragraphs, _markerA), ''),
          _paragraphs,
          reason:
              'removing the marker line left a different body, so something '
              'else in the row changed too',
        );
      });
    }

    testWidgets('two insertions keep the spacing around both', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'image', title: 'Image', body: _paragraphs);
      await pumpApp(tester, database, initialLocation: '/notes/image');
      final controller = richBodyController(tester)!;

      insertImageMarker(
        controller,
        controller.document.toPlainText().indexOf('terracotta'),
        'aaaa',
      );
      insertImageMarker(
        controller,
        controller.document.toPlainText().indexOf('thermostat'),
        'bbbb',
      );
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      final stored = (await database.noteById('image'))!.body;
      var expected = _paragraphs;
      expected = _midLine(expected, expected.indexOf('terracotta'), _markerA);
      expected = _midLine(expected, expected.indexOf('thermostat'), _markerB);
      // ignore: avoid_print
      print('CASE two insertions\n  AFTER="${_escaped(stored)}"');
      expect(
        stored,
        expected,
        reason:
            "the second insertion lost the first one's spacing, or the "
            'paragraphs around it',
      );
    });

    testWidgets('a checklist, a heading and a list keep their blank lines', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'image', title: 'Image', body: _mixed);
      await pumpApp(tester, database, initialLocation: '/notes/image');
      final controller = richBodyController(tester)!;

      insertImageMarker(
        controller,
        controller.document.toPlainText().indexOf('terracotta'),
        'aaaa',
      );
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      final stored = (await database.noteById('image'))!.body;
      final expected = _midLine(_mixed, _mixed.indexOf('terracotta'), _markerA);
      // ignore: avoid_print
      print('CASE mixed\n  AFTER="${_escaped(stored)}"');
      expect(
        stored,
        expected,
        reason: 'a marker in one paragraph rewrote the blocks around it',
      );
    });
  });
}
