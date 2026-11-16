library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/note_body_projection.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_core/synapse_core.dart';

import 'notes_flow_test.dart' show richBodyController, seedNote;
import 'support/test_harness.dart';

String? _listOf(RichTextBody body, int index) {
  final line = documentLines(body.controller.document)[index];
  final value = line.style.toJson()?[quill.Attribute.list.key];
  return value?.toString();
}

void _tapBox(RichTextBody body, {required bool checked}) =>
    _tapBoxIn(body.controller, checked: checked);

void _tapBoxIn(quill.QuillController controller, {required bool checked}) {
  final line = documentLines(controller.document).first;
  controller.formatText(
    line.documentOffset + line.length - 1,
    0,
    checked ? quill.Attribute.checked : quill.Attribute.unchecked,
  );
}

void main() {
  group('the bridge', () {
    test('opens a checklist line as a Quill checkbox, not as text', () {
      final body = RichTextBody.fromSource('- [ ] milk\n- [x] eggs\n');
      addTearDown(body.dispose);

      expect(
        body.controller.document.toPlainText(),
        'milk\neggs\n',
        reason: 'a box typed as text is characters the reader could edit',
      );
      expect(_listOf(body, 0), 'unchecked');
      expect(_listOf(body, 1), 'checked');
    });

    test('an unedited checklist note is rebuilt character for character', () {
      const source = '- [ ] milk\n- [X] bread\n\nA paragraph.\n';
      final body = RichTextBody.fromSource(source);
      addTearDown(body.dispose);

      expect(
        body.markdown(),
        source,
        reason: 'the reader\'s own `[X]` survives while the block is clean',
      );
    });

    test('a tick the reader makes is the change that reaches the note', () {
      const source = '- [ ] milk\n- [ ] eggs\n';
      final body = RichTextBody.fromSource(source);
      addTearDown(body.dispose);

      _tapBox(body, checked: true);

      expect(
        body.markdown(),
        '- [x] milk\n- [ ] eggs\n',
        reason: 'the tick left the note, which is the whole point of a box',
      );
    });

    test('an untick reaches the note too', () {
      final body = RichTextBody.fromSource('- [x] milk\n');
      addTearDown(body.dispose);

      _tapBox(body, checked: false);

      expect(body.markdown(), '- [ ] milk\n');
    });

    test('editing a checked item keeps it checked', () {
      final body = RichTextBody.fromSource('- [x] milk\n');
      addTearDown(body.dispose);

      body.controller.replaceText(0, 4, 'bread', null);

      expect(
        body.markdown(),
        '- [x] bread\n',
        reason: 'a rewrite must not lose the state the reader set',
      );
    });

    test('a plain note is untouched by any of this', () {
      const source = 'Buy a descaler.\n\nSecond paragraph.\n';
      final body = RichTextBody.fromSource(source);
      addTearDown(body.dispose);

      expect(body.markdown(), source);
      expect(_listOf(body, 0), isNull);
    });

    test('the toolbar key turns a paragraph into a checkbox', () {
      final body = RichTextBody.fromSource('milk\n');
      addTearDown(body.dispose);

      _tapBox(body, checked: false);

      expect(
        body.markdown(),
        '- [ ] milk\n',
        reason: 'the key\'s effect has to be Markdown the grammar reads back',
      );
    });
  });

  group('the box on the note paper', () {
    testWidgets(
      'an open box is the paper and its ink, never the dark theme surface',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final database = createTestDatabase();
        addTearDown(database.close);
        await seedNote(
          database,
          id: 'list',
          title: 'List',
          body: '- [ ] milk\n- [x] eggs\n',
        );
        await pumpApp(tester, database, initialLocation: '/notes/list');

        final boxes = find.byType(quill.QuillCheckboxPoint);
        expect(boxes, findsNWidgets(2));

        expect(
          find.descendant(
            of: boxes.at(0),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is Material &&
                  widget.color == SynapseTheme.darkScheme.surface,
            ),
          ),
          findsNothing,
          reason:
              'an open box is the note paper with an outline, not a filled '
              'dark square',
        );

        final ink = SynapsePaperTone.neutral.ink;
        final open = tester.widget<Icon>(
          find.descendant(of: boxes.at(0), matching: find.byType(Icon)),
        );
        expect(open.icon, LucideIcons.square);
        expect(open.color, ink.withValues(alpha: SynapsePaperTone.quietInk));

        final ticked = tester.widget<Icon>(
          find.descendant(of: boxes.at(1), matching: find.byType(Icon)),
        );
        expect(ticked.icon, LucideIcons.square_check);
        expect(ticked.color, ink);
      },
    );
  });

  group('the stored row', () {
    testWidgets('a checklist note opens with a real checkbox on every line', (
      tester,
    ) async {
      const stored = '- [ ] milk\n- [x] eggs\n';
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'list', title: 'List', body: stored);
      await pumpApp(tester, database, initialLocation: '/notes/list');

      final controller = richBodyController(tester)!;
      final lines = documentLines(controller.document);
      expect(lines, hasLength(2));
      const expected = ['unchecked', 'checked'];
      for (var index = 0; index < expected.length; index++) {
        final value = lines[index].style
            .toJson()?[quill.Attribute.list.key]
            ?.toString();
        expect(value, expected[index]);
      }

      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();
      expect((await database.noteById('list'))?.body, stored);
    });

    testWidgets('a tick reaches the note after the debounce', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'list',
        title: 'List',
        body: '- [ ] milk\n- [ ] eggs\n',
      );
      await pumpApp(tester, database, initialLocation: '/notes/list');
      final controller = richBodyController(tester)!;

      _tapBoxIn(controller, checked: true);

      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      expect(
        (await database.noteById('list'))?.body,
        '- [x] milk\n- [ ] eggs\n',
        reason: 'a box ticked on screen and open in storage is not a checkbox',
      );
    });

    testWidgets('the toolbar key produces a checklist the app recognises', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'list', title: 'List', body: 'milk\n');
      await pumpApp(tester, database, initialLocation: '/notes/list');
      final controller = richBodyController(tester)!;

      _tapBoxIn(controller, checked: false);
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      final body = (await database.noteById('list'))?.body;
      expect(body, '- [ ] milk\n');

      expect(MarkdownProjection.of(body!).blocks.single.kind, 'checklist');
      expect(MarkdownProjection.of(body).blocks.single.checked, isFalse);
    });

    testWidgets('an unedited checklist note is not rewritten by a save', (
      tester,
    ) async {
      const stored = '- [X] bread\n';
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'list', title: 'List', body: stored);
      await pumpApp(tester, database, initialLocation: '/notes/list');
      final controller = richBodyController(tester)!;

      controller.replaceText(5, 0, '!', null);
      controller.replaceText(5, 1, '', null);
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      expect(
        (await database.noteById('list'))?.body,
        stored,
        reason:
            'a clean block is re-emitted from its carried source, `[X]` '
            'and all',
      );
    });
  });
}
