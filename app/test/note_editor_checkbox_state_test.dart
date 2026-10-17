library;

import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/note_body_projection.dart';
import 'package:synapse_app/data/app_database.dart';

import 'notes_flow_test.dart'
    show
        cardTitled,
        closeEditor,
        editorTitleField,
        locationOf,
        repositoryFor,
        seedNote,
        settleSave,
        startNewNote;
import 'support/note_body.dart';
import 'support/test_harness.dart';

Future<String> storedBody(AppDatabase database, String id) async =>
    (await repositoryFor(database).getNote(id)).valueOrNull!.body;

List<String?> reopenedBoxes(String storedBody) {
  final body = EditorBody.open(storedBody);
  addTearDown(body.dispose);
  if (body is! RichTextBody) {
    throw StateError('the stored row did not reopen as rich text: $storedBody');
  }
  return [
    for (final line in documentLines(body.controller.document))
      line.style.toJson()?[quill.Attribute.list.key]?.toString(),
  ];
}

Future<String> startNote(
  WidgetTester tester,
  AppDatabase database,
  String text,
) async {
  await pumpApp(tester, database);
  await startNewNote(tester);
  final id = locationOf(tester).substring('/notes/'.length);
  await typeBody(tester, text);
  return id;
}

void boxLine(
  quill.QuillController controller,
  int index, {
  required bool checked,
}) {
  final line = documentLines(controller.document)[index];
  controller.formatText(
    line.documentOffset + line.length - 1,
    0,
    checked ? quill.Attribute.checked : quill.Attribute.unchecked,
  );
}

Future<void> tapBox(WidgetTester tester, int index) async {
  await tester.tap(find.byType(quill.QuillCheckboxPoint).at(index));
  await tester.pump();
}

void main() {
  group('a checklist made in a new note (the document fallback)', () {
    testWidgets('unchecked → tapped → saved → reopened ticked', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final id = await startNote(tester, database, 'milk');
      final controller = richBodyController(tester)!;

      boxLine(controller, 0, checked: false);
      await tester.pump();
      await settleSave(tester);
      expect(
        await storedBody(database, id),
        '- [ ] milk\n',
        reason: 'a box made in a new note must be on the stored row already',
      );

      await tapBox(tester, 0);
      await settleSave(tester);
      final row = await storedBody(database, id);
      expect(
        row,
        '- [x] milk\n',
        reason: 'the tap is a change the save path has to see',
      );
      expect(reopenedBoxes(row), ['checked']);
    });

    testWidgets('ticked → tapped → saved → reopened unticked', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final id = await startNote(tester, database, 'milk');
      final controller = richBodyController(tester)!;

      boxLine(controller, 0, checked: true);
      await tester.pump();
      await settleSave(tester);
      expect(await storedBody(database, id), '- [x] milk\n');

      await tapBox(tester, 0);
      await settleSave(tester);
      final row = await storedBody(database, id);
      expect(
        row,
        '- [ ] milk\n',
        reason: 'an untick is the same change, the other way',
      );
      expect(reopenedBoxes(row), ['unchecked']);
    });

    testWidgets('three boxes keep their states independently', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final id = await startNote(tester, database, 'milk\neggs\nbread');
      final controller = richBodyController(tester)!;

      boxLine(controller, 0, checked: true);
      boxLine(controller, 1, checked: false);
      boxLine(controller, 2, checked: true);
      await tester.pump();
      await settleSave(tester);
      const stored = '- [x] milk\n- [ ] eggs\n- [x] bread\n';
      expect(await storedBody(database, id), stored);
      expect(reopenedBoxes(stored), ['checked', 'unchecked', 'checked']);

      await tapBox(tester, 1);
      await settleSave(tester);
      final row = await storedBody(database, id);
      expect(row, '- [x] milk\n- [x] eggs\n- [x] bread\n');
      expect(reopenedBoxes(row), ['checked', 'checked', 'checked']);
    });

    testWidgets('a later edit elsewhere resets no box', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final id = await startNote(tester, database, 'milk\neggs\nbread');
      final controller = richBodyController(tester)!;

      boxLine(controller, 0, checked: true);
      boxLine(controller, 1, checked: false);
      boxLine(controller, 2, checked: true);
      await tester.pump();
      await settleSave(tester);

      final line = documentLines(controller.document)[2];
      controller.replaceText(
        line.documentOffset + 'bread'.length,
        0,
        ' and butter',
        null,
      );
      await tester.pump();
      await settleSave(tester);

      final row = await storedBody(database, id);
      expect(row, '- [x] milk\n- [ ] eggs\n- [x] bread and butter\n');
      expect(reopenedBoxes(row), ['checked', 'unchecked', 'checked']);
    });
  });

  group('a stored checklist note (the block path)', () {
    testWidgets('a tap still reaches the row and the reopen', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'list',
        title: 'List',
        body: '- [ ] milk\n- [x] eggs\n',
      );
      await pumpApp(tester, database, initialLocation: '/notes/list');

      await tapBox(tester, 0);
      await settleSave(tester);
      expect(await storedBody(database, 'list'), '- [x] milk\n- [x] eggs\n');

      await tapBox(tester, 1);
      await settleSave(tester);
      final row = await storedBody(database, 'list');
      expect(row, '- [x] milk\n- [ ] eggs\n');
      expect(reopenedBoxes(row), ['checked', 'unchecked']);
    });

    testWidgets('the app\'s own reopen draws the tick the row holds', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await pumpApp(tester, database);
      await startNewNote(tester);
      final id = locationOf(tester).substring('/notes/'.length);
      await tester.enterText(editorTitleField(), 'Milk');
      await typeBody(tester, 'milk');
      final controller = richBodyController(tester)!;
      boxLine(controller, 0, checked: false);
      await tester.pump();
      await settleSave(tester);

      await tapBox(tester, 0);
      await settleSave(tester);
      expect(await storedBody(database, id), '- [x] milk\n');

      await closeEditor(tester);
      await tester.tap(cardTitled('Milk'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));

      final reopened = richBodyController(tester)!;
      final line = documentLines(reopened.document).first;
      expect(
        line.style.toJson()?[quill.Attribute.list.key],
        quill.Attribute.checked.value,
        reason: 'the reopened editor draws the state the row holds',
      );
    });
  });

  group('a mixed note', () {
    testWidgets(
      'loads whole, one tick rewrites only its own line, and reopens',
      (tester) async {
        const stored =
            '# Shopping\n'
            '\n'
            '- [x] milk\n'
            '- [ ] basil\n'
            '\n'
            '1. flowerpots\n'
            '2. soil\n'
            '\n'
            '![image](synapse-attachment:aaaa)\n'
            '\n'
            'A **bold** and *italic* paragraph.\n';
        final database = createTestDatabase();
        addTearDown(database.close);
        await seedNote(database, id: 'mixed', title: 'Shopping', body: stored);
        await pumpApp(tester, database, initialLocation: '/notes/mixed');

        final controller = richBodyController(tester)!;

        expect(structureOf(controller.document), _mixed(basil: 'unchecked'));
        expect(structureOf(controller.document), hasLength(7));

        await tapBox(tester, 1);
        await settleSave(tester);

        final row = await storedBody(database, 'mixed');
        expect(row, stored.replaceFirst('- [ ] basil', '- [x] basil'));

        final reopened = EditorBody.open(row);
        addTearDown(reopened.dispose);
        if (reopened is! RichTextBody) {
          throw StateError('the mixed row did not reopen as rich text: $row');
        }
        expect(
          structureOf(reopened.controller.document),
          _mixed(basil: 'checked'),
        );
      },
    );
  });
}

List<Map<String, Object?>> structureOf(quill.Document document) => [
  for (final line in documentLines(document))
    {
      'header': line.style.toJson()?[quill.Attribute.header.key],
      'list': listKindOf(line),
      'box': listCheckedOf(line),
      'text': markdownInline(line),
      'embeds': [
        for (final child in line.children)
          if (child is quill.Embed) child.value.data,
      ],
    },
];

List<Map<String, Object?>> _mixed({required String basil}) {
  final checked = basil == 'checked';
  return [
    {'header': 1, 'list': null, 'box': null, 'text': 'Shopping', 'embeds': []},
    {
      'header': null,
      'list': 'checked',
      'box': true,
      'text': 'milk',
      'embeds': [],
    },
    {
      'header': null,
      'list': basil,
      'box': checked,
      'text': 'basil',
      'embeds': [],
    },
    {
      'header': null,
      'list': 'ordered',
      'box': null,
      'text': 'flowerpots',
      'embeds': [],
    },
    {
      'header': null,
      'list': 'ordered',
      'box': null,
      'text': 'soil',
      'embeds': [],
    },
    {
      'header': null,
      'list': null,
      'box': null,
      'text': '',
      'embeds': ['aaaa'],
    },
    {
      'header': null,
      'list': null,
      'box': null,
      'text': 'A **bold** and *italic* paragraph.',
      'embeds': [],
    },
  ];
}
