library;

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/note_body_projection.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/presentation/editor/note_editing_toolbar.dart';
import 'package:synapse_app/presentation/notebook/note_tag_picker.dart';

import 'notes_flow_test.dart' show editorBodyField, seedNote;
import 'note_editor_keyboard_inset_test.dart' show setKeyboard, usePhoneScreen;
import 'support/accessibility.dart';
import 'support/note_body.dart';
import 'support/test_harness.dart';
import 'support/strings.dart';

const double _keyboardHeight = 300;

const double _phoneWidth = 390;
const double _phoneHeight = 780;

const double _visibleBottom = _phoneHeight - _keyboardHeight;

final List<String> _keyNames = [
  'Bold',
  'Italic',
  'Code',
  'Heading',
  'Bulleted list',
  'Numbered list',
  'Checklist',
  'Image',
  'Tags',
  englishStrings.editorPaperColour,
];

Future<void> openNote(
  WidgetTester tester,
  AppDatabase database, {
  required String body,
  String id = 'probe',
  String title = 'Probe note',
}) async {
  await seedNote(database, id: id, title: title, body: body);
  await pumpApp(tester, database, initialLocation: '/notes/$id');
}

Future<void> focusAndRaiseKeyboard(WidgetTester tester) async {
  richBodyEditor(tester)!.focusNode.requestFocus();
  await tester.pump();
  await setKeyboard(tester, up: true);
}

Finder toolbar() => find.byKey(noteEditingToolbar);

Finder toolbarKey(String name) =>
    find.descendant(of: toolbar(), matching: find.byTooltip(name));

TextSelection selection(WidgetTester tester) =>
    richBodyController(tester)!.selection;

Finder toolbarButton(String name) => find.byWidgetPredicate(
  (widget) => widget is IconButton && widget.tooltip == name,
  description: 'the "$name" key',
);

bool keyActive(WidgetTester tester, String name) =>
    tester.widget<IconButton>(toolbarButton(name)).isSelected ?? false;

List<Map<String, dynamic>> documentOps(quill.QuillController controller) =>
    controller.document.toDelta().toJson().cast<Map<String, dynamic>>();

Map<String, dynamic>? opContaining(
  quill.QuillController controller,
  String text,
) {
  for (final op in documentOps(controller)) {
    final insert = op['insert'];
    if (insert is String && insert.contains(text)) return op;
  }
  return null;
}

bool opHasAttribute(Map<String, dynamic>? op, String attribute) {
  final attributes = op?['attributes'];
  return attributes is Map && attributes[attribute] == true;
}

Future<void> typeAtCaret(WidgetTester tester, String text) async {
  final controller = richBodyController(tester)!;
  final at = controller.selection.start;
  controller.replaceText(
    at,
    0,
    text,
    TextSelection.collapsed(offset: at + text.length),
  );
  await tester.pump();
}

String? _listAttributeOf(quill.QuillController controller) =>
    _listOfLine(documentLines(controller.document).first);

String? _listOfLine(quill.Line line) =>
    line.style.toJson()?[quill.Attribute.list.key]?.toString();

void main() {
  group('the toolbar is derived from the keyboard, not from a flag', () {
    testWidgets(
      'it is absent while the keyboard is down, and appears with it',
      (tester) async {
        usePhoneScreen(tester);
        final database = createTestDatabase();
        addTearDown(database.close);
        await seedNote(
          database,
          id: 'probe',
          title: 'Probe note',
          body: 'The spare key is under the third flowerpot.',
        );
        await pumpApp(tester, database, initialLocation: '/notes/probe');

        expect(toolbar(), findsNothing);

        await focusAndRaiseKeyboard(tester);
        expect(toolbar(), findsOneWidget);

        await setKeyboard(tester, up: false);
        expect(toolbar(), findsNothing);

        await setKeyboard(tester, up: true);
        expect(toolbar(), findsOneWidget);
      },
    );

    testWidgets('focus without a keyboard is not enough', (tester) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'A short note.',
      );
      await pumpApp(tester, database, initialLocation: '/notes/probe');

      richBodyEditor(tester)!.focusNode.requestFocus();
      await tester.pump();

      expect(richBodyEditor(tester)!.focusNode.hasFocus, isTrue);
      expect(toolbar(), findsNothing);
    });

    testWidgets('the keyboard without the focus is not enough either', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'A short note.',
      );
      await pumpApp(tester, database, initialLocation: '/notes/probe');

      await setKeyboard(tester, up: true);
      expect(richBodyEditor(tester)!.focusNode.hasFocus, isFalse);
      expect(toolbar(), findsNothing);
    });

    testWidgets('it sits above the keyboard and inside the safe area', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'The spare key is under the third flowerpot.',
      );
      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await focusAndRaiseKeyboard(tester);

      final bar = tester.getRect(toolbar());
      expect(
        bar.bottom,
        lessThanOrEqualTo(_visibleBottom),
        reason:
            'the toolbar must not reach behind the keyboard; it ends at '
            '${bar.bottom} and the keyboard starts at $_visibleBottom',
      );
      expect(
        bar.height,
        SynapseSizing.toolbarHeight,
        reason: 'the bar is the declared token, not a computed height',
      );

      expect(
        _visibleBottom - bar.bottom,
        lessThanOrEqualTo(SynapseSpacing.xs),
        reason:
            'the bar floats at ${bar.bottom} with the keyboard at '
            '$_visibleBottom, so something is between them',
      );

      const shortKeyboard = 220.0;
      tester.view.viewInsets = FakeViewPadding(bottom: shortKeyboard * 3);
      await tester.pumpAndSettle();
      final shorter = tester.getRect(toolbar());
      expect(
        shorter.bottom,
        lessThanOrEqualTo(_phoneHeight - shortKeyboard),
        reason:
            'at a $shortKeyboard-pixel keyboard the bar still ends at or above '
            'it; it ends at ${shorter.bottom}',
      );
      expect(
        shorter.height,
        SynapseSizing.toolbarHeight,
        reason: 'the bar keeps its declared height at the second geometry',
      );

      expect(shorter.width, _phoneWidth);
    });

    testWidgets('the bar scrolls horizontally on a narrow screen and every key '
        'keeps its declared size', (tester) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'A short note.',
      );
      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await focusAndRaiseKeyboard(tester);

      final bar = tester.getRect(toolbar());
      expect(bar.width, _phoneWidth);
      expect(
        SynapseSizing.toolbarKey * _keyNames.length,
        greaterThan(bar.width),
        reason:
            'this fixture no longer exercises scrolling: '
            '${SynapseSizing.toolbarKey * _keyNames.length} keys fit '
            '${bar.width}',
      );
      for (final name in _keyNames) {
        final size = tester.getSize(toolbarKey(name));
        expect(
          size.width,
          SynapseSizing.toolbarKey,
          reason: 'the "$name" key shrank to fit instead of scrolling',
        );
        expect(size.height, SynapseSizing.toolbarKey);
      }

      final before = tester.getRect(
        toolbarKey(englishStrings.editorPaperColour),
      );
      expect(
        before.center.dx,
        greaterThan(bar.right),
        reason:
            '${englishStrings.editorPaperColour} is already reachable at ${before.center.dx}, so this '
            'test is not measuring a scroll',
      );

      final scrollable = find.descendant(
        of: toolbar(),
        matching: find.byType(Scrollable),
      );
      expect(scrollable, findsOneWidget);
      final position = tester.state<ScrollableState>(scrollable).position;
      expect(position.pixels, 0);

      await tester.dragFrom(
        tester.getTopLeft(toolbar()) + const Offset(10, 2),
        const Offset(-160, 0),
      );
      await tester.pumpAndSettle();

      expect(
        position.pixels,
        greaterThan(0),
        reason: 'dragging the bar did not scroll it',
      );

      final after = tester.getRect(
        toolbarKey(englishStrings.editorPaperColour),
      );
      expect(
        after.center.dx,
        lessThanOrEqualTo(bar.right),
        reason:
            '${englishStrings.editorPaperColour} is still off the bar after scrolling: its centre is at '
            '${after.center.dx} and the bar ends at ${bar.right}',
      );
      expect(after.center.dx, greaterThanOrEqualTo(bar.left));
    });

    testWidgets('scrolling the bar moves neither the note nor the selection', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'One line.\nSecond line.',
      );
      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await focusAndRaiseKeyboard(tester);

      final controller = richBodyController(tester)!;
      controller.updateSelection(
        const TextSelection(baseOffset: 4, extentOffset: 8),
        quill.ChangeSource.local,
      );
      await tester.pump();
      final noteTop = tester.getTopLeft(editorBodyField());

      final scrollable = find.descendant(
        of: toolbar(),
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(scrollable).position;

      await tester.dragFrom(
        tester.getTopLeft(toolbar()) + const Offset(10, 2),
        const Offset(-160, 0),
      );
      await tester.pumpAndSettle();

      expect(position.pixels, greaterThan(0));

      expect(
        tester.getTopLeft(editorBodyField()),
        noteTop,
        reason: 'scrolling the toolbar moved the note',
      );
      final selection = controller.selection;
      expect(selection.baseOffset, 4);
      expect(selection.extentOffset, 8);
      expect(
        controller.document.toPlainText().substring(
          selection.start,
          selection.end,
        ),
        'line',
        reason: 'scrolling the toolbar disturbed the selection',
      );
    });
  });

  group('the ten actions', () {
    testWidgets('all ten are drawn, named, reachable and ≥48 dp', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'A short note.',
      );
      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await focusAndRaiseKeyboard(tester);

      expect(toolbar(), findsOneWidget);
      for (final name in _keyNames) {
        final key = toolbarKey(name);
        expect(key, findsOneWidget, reason: 'the "$name" key is not drawn');

        await tester.ensureVisible(key);
        await tester.pumpAndSettle();

        expectAnnounced(tester, key, name);
        expectMinimumTarget(tester, key);

        expect(tester.getSize(key).width, SynapseSizing.toolbarKey);
        expect(tester.getSize(key).height, SynapseSizing.toolbarKey);
      }

      expect(toolbarKey('More formatting'), findsNothing);
      handle.dispose();
    });

    testWidgets('the tenth key is a circular sweep of palette tones, sized to '
        'the other keys', (tester) async {
      final handle = tester.ensureSemantics();
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'paper-key',
        title: 'Paper key',
        body: 'A short note.',
      );
      await pumpApp(tester, database, initialLocation: '/notes/paper-key');
      await focusAndRaiseKeyboard(tester);

      final paper = find.byKey(notePaperKey);
      expect(paper, findsOneWidget, reason: 'the paper key is not drawn');
      expect(
        tester.getRect(paper).left,
        greaterThanOrEqualTo(tester.getRect(toolbarKey('Tags')).right),
        reason: 'the paper key must come after Tags',
      );

      expect(tester.getSize(paper).width, SynapseSizing.toolbarKey);
      expect(tester.getSize(paper).height, SynapseSizing.toolbarKey);

      expectAnnounced(
        tester,
        toolbarKey(englishStrings.editorPaperColour),
        englishStrings.editorPaperColour,
      );

      final disc = find.descendant(
        of: paper,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).gradient != null,
        ),
      );
      expect(disc, findsOneWidget);
      final decoration =
          tester.widget<DecoratedBox>(disc).decoration as BoxDecoration;
      expect(decoration.shape, BoxShape.circle);

      expect(tester.getSize(disc).width, SynapseSizing.toolbarKey);
      expect(tester.getSize(disc).height, SynapseSizing.toolbarKey);

      final gradient = decoration.gradient!;
      final colors = switch (gradient) {
        SweepGradient(:final colors) => colors,
        LinearGradient(:final colors) => colors,
        _ => fail('the paper key draws ${gradient.runtimeType}, not a sweep'),
      };
      expect(
        colors.length,
        greaterThanOrEqualTo(4),
        reason: 'the key must sweep at least four palette tones',
      );
      final palettePapers = {
        for (final tone in SynapsePaperPalette.tones) tone.paper.toARGB32(),
      };
      expect(
        colors.map((color) => color.toARGB32()).toSet().length,
        greaterThanOrEqualTo(4),
        reason: 'four stops that are the same colour are not a multicolour key',
      );
      for (final color in colors) {
        expect(
          palettePapers,
          contains(color.toARGB32()),
          reason: 'the key introduced a colour the palette does not declare',
        );
      }
      handle.dispose();
    });

    testWidgets('a key does not take the focus away from the body', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'A short note.',
      );
      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await focusAndRaiseKeyboard(tester);

      for (final name in const ['Bulleted list', 'Checklist']) {
        await tester.tap(toolbarKey(name));
        await tester.pump();
        expect(toolbar(), findsOneWidget);
        expect(
          richBodyEditor(tester)!.focusNode.hasFocus,
          isTrue,
          reason: 'the body must keep the focus the toolbar is derived from',
        );
      }
    });

    testWidgets('the checklist key boxes the line it is on, and no other', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'One line.\nSecond line.',
      );
      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await focusAndRaiseKeyboard(tester);

      final controller = richBodyController(tester)!;
      controller.updateSelection(
        const TextSelection.collapsed(offset: 3),
        quill.ChangeSource.local,
      );
      await tester.pump();

      await tester.tap(toolbarKey('Checklist'));
      await tester.pump();
      final boxed = documentLines(controller.document);
      expect(_listOfLine(boxed[0]), 'unchecked');

      expect(
        _listOfLine(boxed[1]),
        isNull,
        reason: 'the key boxed a line the reader was not on',
      );

      await tester.tap(toolbarKey('Checklist'));
      await tester.pump();
      expect(_listOfLine(documentLines(controller.document)[0]), isNull);
    });

    testWidgets('every key runs its own action and no other', (tester) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'One line.\nSecond line.',
      );
      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await focusAndRaiseKeyboard(tester);

      final controller = richBodyController(tester)!;
      controller.updateSelection(
        const TextSelection.collapsed(offset: 3),
        quill.ChangeSource.local,
      );
      await tester.pump();

      await tester.tap(toolbarKey('Bulleted list'));
      await tester.pump();
      expect(
        _listAttributeOf(richBodyController(tester)!),
        'bullet',
        reason: 'the bulleted-list key sets the line\'s list attribute',
      );
      expect(
        richBodyController(tester)!.document.toPlainText(),
        'One line.\nSecond line.\n',
        reason: 'no `- ` is typed: the marker is structure',
      );

      await tester.tap(toolbarKey('Checklist'));
      await tester.pump();

      expect(
        richBodyController(tester)!.document.toPlainText(),
        'One line.\nSecond line.\n',
        reason: 'the checklist key writes structure, not a literal marker',
      );
      expect(
        _listAttributeOf(richBodyController(tester)!),
        'unchecked',
        reason: 'the box is the document line\'s list attribute',
      );

      final before = richBodyController(tester)!.document.toPlainText();
      await tester.ensureVisible(toolbarKey('Tags'));
      await tester.pumpAndSettle();
      await tester.tap(toolbarKey('Tags'));
      await tester.pumpAndSettle();
      expect(
        richBodyController(tester)!.document.toPlainText(),
        before,
        reason: 'the Tags seam must not edit the note it opens over',
      );

      expect(find.byType(NoteTagPickerSheet), findsOneWidget);
      await tester.tap(find.byTooltip('Close the tag picker'));
      await tester.pumpAndSettle();
      expect(toolbar(), findsOneWidget);
    });
  });

  group('the active state comes from the document, never a local bool', () {
    testWidgets('an inline key is active at the document, follows the caret, '
        'turns off when tapped again, and follows a reopen', (tester) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'active',
        title: 'Active',
        body: 'alpha bravo\n\ncharlie delta\n',
      );
      await pumpApp(tester, database, initialLocation: '/notes/active');
      await focusAndRaiseKeyboard(tester);
      final controller = richBodyController(tester)!;

      expect(keyActive(tester, 'Bold'), isFalse);

      controller.updateSelection(
        const TextSelection(baseOffset: 0, extentOffset: 5),
        quill.ChangeSource.local,
      );
      await tester.pump();
      await tester.tap(toolbarKey('Bold'));
      await tester.pump();
      expect(
        keyActive(tester, 'Bold'),
        isTrue,
        reason: 'the word was just bolded, so the key must be lit',
      );

      controller.updateSelection(
        const TextSelection.collapsed(offset: 15),
        quill.ChangeSource.local,
      );
      await tester.pump();
      expect(
        keyActive(tester, 'Bold'),
        isFalse,
        reason: 'the caret is on an unformatted line and the key is still lit',
      );

      controller.updateSelection(
        const TextSelection.collapsed(offset: 2),
        quill.ChangeSource.local,
      );
      await tester.pump();
      expect(
        keyActive(tester, 'Bold'),
        isTrue,
        reason: 'the caret is inside the bold word and the key is not lit',
      );

      controller.updateSelection(
        const TextSelection(baseOffset: 0, extentOffset: 5),
        quill.ChangeSource.local,
      );
      await tester.pump();
      await tester.tap(toolbarKey('Bold'));
      await tester.pump();
      expect(
        keyActive(tester, 'Bold'),
        isFalse,
        reason: 'tapping a lit Bold key did not take the bold away',
      );
      final attributes = controller.document.toDelta().toJson();
      expect(
        attributes.toString(),
        isNot(contains('bold: true')),
        reason:
            'the next tap has to write the removal, not leave the attribute',
      );

      controller.updateSelection(
        const TextSelection(baseOffset: 0, extentOffset: 5),
        quill.ChangeSource.local,
      );
      await tester.tap(toolbarKey('Bold'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();
      final stored = await database.noteById('active');
      expect(stored?.body, contains('**alpha**'));

      await pumpApp(tester, database, initialLocation: '/notes/active');
      await focusAndRaiseKeyboard(tester);
      final reopened = richBodyController(tester)!;
      reopened.updateSelection(
        const TextSelection(baseOffset: 0, extentOffset: 5),
        quill.ChangeSource.local,
      );
      await tester.pump();
      expect(
        keyActive(tester, 'Bold'),
        isTrue,
        reason: 'the reopened note is bold but the bar does not say so',
      );
    });

    testWidgets('a mixed selection reads inactive for the inline keys', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'mixed',
        title: 'Mixed',
        body: 'mix plain\n',
      );
      await pumpApp(tester, database, initialLocation: '/notes/mixed');
      await focusAndRaiseKeyboard(tester);
      final controller = richBodyController(tester)!;

      controller.formatText(0, 3, quill.Attribute.bold);
      await tester.pump();

      controller.updateSelection(
        const TextSelection(baseOffset: 0, extentOffset: 9),
        quill.ChangeSource.local,
      );
      await tester.pump();

      expect(
        keyActive(tester, 'Bold'),
        isFalse,
        reason:
            'a mixed selection must not claim a uniform bold state; Quill '
            'reports only attributes common to the whole range',
      );

      controller.updateSelection(
        const TextSelection(baseOffset: 0, extentOffset: 3),
        quill.ChangeSource.local,
      );
      await tester.pump();
      expect(keyActive(tester, 'Bold'), isTrue);
    });

    testWidgets('the block keys follow the line the selection starts on, and a '
        'restored note shows its own styles', (tester) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'blocks',
        title: 'Blocks',
        body:
            '# One\n'
            '\n'
            '## Two\n'
            '\n'
            '- bullet\n'
            '\n'
            '1. numbered\n'
            '\n'
            '- [ ] checklist\n',
      );
      await pumpApp(tester, database, initialLocation: '/notes/blocks');
      await focusAndRaiseKeyboard(tester);
      final controller = richBodyController(tester)!;
      final text = controller.document.toPlainText();

      Future<void> caretAt(int offset) async {
        controller.updateSelection(
          TextSelection.collapsed(offset: offset),
          quill.ChangeSource.local,
        );
        await tester.pump();
      }

      await caretAt(2);
      expect(
        keyActive(tester, 'Heading'),
        isFalse,
        reason: 'a level-1 heading is not what the Heading key toggles',
      );
      await caretAt(text.indexOf('Two'));
      expect(keyActive(tester, 'Heading'), isTrue);

      await caretAt(text.indexOf('bullet'));
      expect(keyActive(tester, 'Bulleted list'), isTrue);
      expect(keyActive(tester, 'Numbered list'), isFalse);

      await caretAt(text.indexOf('numbered'));
      expect(keyActive(tester, 'Numbered list'), isTrue);
      expect(keyActive(tester, 'Bulleted list'), isFalse);

      await caretAt(text.indexOf('checklist'));
      expect(keyActive(tester, 'Checklist'), isTrue);
      expect(keyActive(tester, 'Bulleted list'), isFalse);

      await caretAt(text.indexOf('Two'));
      await tester.tap(toolbarKey('Heading'));
      await tester.pump();
      expect(keyActive(tester, 'Heading'), isFalse);

      await tester.tap(toolbarKey('Bulleted list'));
      await tester.pump();
      expect(
        keyActive(tester, 'Bulleted list'),
        isTrue,
        reason: 'the marker the key wrote is not being read back as active',
      );
    });

    testWidgets('the bar does not change size or shift when a state changes', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'size',
        title: 'Size',
        body: 'alpha bravo\n',
      );
      await pumpApp(tester, database, initialLocation: '/notes/size');
      await focusAndRaiseKeyboard(tester);
      final controller = richBodyController(tester)!;

      final barAtRest = tester.getRect(toolbar());
      final keysAtRest = {
        for (final name in _keyNames) name: tester.getRect(toolbarKey(name)),
      };
      expect(keyActive(tester, 'Bold'), isFalse);

      controller.updateSelection(
        const TextSelection(baseOffset: 0, extentOffset: 5),
        quill.ChangeSource.local,
      );
      await tester.pump();
      await tester.tap(toolbarKey('Bold'));
      await tester.pump();
      expect(keyActive(tester, 'Bold'), isTrue);

      expect(
        tester.getRect(toolbar()),
        barAtRest,
        reason: 'the bar moved or resized when a state changed',
      );
      for (final name in _keyNames) {
        expect(
          tester.getRect(toolbarKey(name)),
          keysAtRest[name],
          reason: 'the "$name" key moved or resized when a state changed',
        );
      }
    });
  });

  group('a collapsed caret is a typing style, not a selection', () {
    testWidgets('Bold at the end leaves the last character alone and bolds the '
        'next thing typed', (tester) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'typing-bold',
        title: 'Typing bold',
        body: 'Hello world\n',
      );
      await pumpApp(tester, database, initialLocation: '/notes/typing-bold');
      await focusAndRaiseKeyboard(tester);
      final controller = richBodyController(tester)!;
      controller.updateSelection(
        const TextSelection.collapsed(offset: 11),
        quill.ChangeSource.local,
      );
      await tester.pump();

      await tester.tap(toolbarKey('Bold'));
      await tester.pump();

      expect(bodyText(tester), 'Hello world');
      expect(
        documentOps(controller).toString(),
        isNot(contains('bold: true')),
        reason: 'the existing text was formatted before anything was typed',
      );
      expect(
        keyActive(tester, 'Bold'),
        isTrue,
        reason: 'the pending typing style is not reflected by the toolbar',
      );
      expect(selection(tester).isCollapsed, isTrue);
      expect(selection(tester).start, 11);

      await typeAtCaret(tester, '!');

      expect(bodyText(tester), 'Hello world!');
      expect(
        opHasAttribute(opContaining(controller, '!'), 'bold'),
        isTrue,
        reason: 'the character typed after activating Bold was not bold',
      );
      expect(
        opHasAttribute(opContaining(controller, 'world'), 'bold'),
        isFalse,
        reason: 'the existing text was changed by the formatting action',
      );
    });

    testWidgets('Italic in the middle leaves the neighbours alone, and turning '
        'it off only affects the next typed run', (tester) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'typing-italic',
        title: 'Typing italic',
        body: 'Hello world\n',
      );
      await pumpApp(tester, database, initialLocation: '/notes/typing-italic');
      await focusAndRaiseKeyboard(tester);
      final controller = richBodyController(tester)!;
      controller.updateSelection(
        const TextSelection.collapsed(offset: 5),
        quill.ChangeSource.local,
      );
      await tester.pump();

      await tester.tap(toolbarKey('Italic'));
      await tester.pump();

      expect(bodyText(tester), 'Hello world');
      expect(
        documentOps(controller).toString(),
        isNot(contains('italic: true')),
        reason: 'the character beside the caret was italicised',
      );
      expect(keyActive(tester, 'Italic'), isTrue);

      await typeAtCaret(tester, 'X');

      expect(bodyText(tester), 'HelloX world');
      expect(opHasAttribute(opContaining(controller, 'X'), 'italic'), isTrue);
      expect(
        opHasAttribute(opContaining(controller, 'Hello'), 'italic'),
        isFalse,
        reason: 'the text before the caret was italicised',
      );
      expect(
        opHasAttribute(opContaining(controller, 'world'), 'italic'),
        isFalse,
        reason: 'the text after the caret was italicised',
      );

      await tester.tap(toolbarKey('Italic'));
      await tester.pump();
      await typeAtCaret(tester, 'Y');

      expect(bodyText(tester), 'HelloXY world');
      expect(opHasAttribute(opContaining(controller, 'X'), 'italic'), isTrue);
      expect(
        opHasAttribute(opContaining(controller, 'Y'), 'italic'),
        isFalse,
        reason: 'the second typed character kept the disabled style',
      );
      expect(
        opHasAttribute(opContaining(controller, 'Hello'), 'italic'),
        isFalse,
      );
    });

    testWidgets('Bold on an empty note styles only the first typed character', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'typing-empty',
        title: 'Typing empty',
        body: '',
      );
      await pumpApp(tester, database, initialLocation: '/notes/typing-empty');
      await focusAndRaiseKeyboard(tester);
      final controller = richBodyController(tester)!;
      expect(controller.document.toPlainText(), '\n');

      await tester.tap(toolbarKey('Bold'));
      await tester.pump();

      expect(
        controller.document.toPlainText(),
        '\n',
        reason: 'activating Bold inserted or changed text',
      );
      expect(keyActive(tester, 'Bold'), isTrue);

      await typeAtCaret(tester, 'A');

      expect(controller.document.toPlainText(), 'A\n');
      expect(opHasAttribute(opContaining(controller, 'A'), 'bold'), isTrue);
    });

    testWidgets('a typing style is saved and reopens as formatting', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'typing-saved',
        title: 'Typing saved',
        body: 'Hello world',
      );
      await pumpApp(tester, database, initialLocation: '/notes/typing-saved');
      await focusAndRaiseKeyboard(tester);
      final controller = richBodyController(tester)!;
      controller.updateSelection(
        const TextSelection.collapsed(offset: 11),
        quill.ChangeSource.local,
      );
      await tester.pump();

      await tester.tap(toolbarKey('Bold'));
      await tester.pump();
      await typeAtCaret(tester, '!');

      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();
      final stored = await database.noteById('typing-saved');
      expect(stored?.body, contains('**!**'));

      await pumpApp(tester, database, initialLocation: '/notes/typing-saved');
      await focusAndRaiseKeyboard(tester);
      final reopened = richBodyController(tester)!;
      expect(bodyText(tester), 'Hello world!');
      expect(opHasAttribute(opContaining(reopened, '!'), 'bold'), isTrue);
      expect(opHasAttribute(opContaining(reopened, 'world'), 'bold'), isFalse);
    });

    testWidgets('a selected range still formats only that range', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'typing-range',
        title: 'Typing range',
        body: 'Hello beautiful world\n',
      );
      await pumpApp(tester, database, initialLocation: '/notes/typing-range');
      await focusAndRaiseKeyboard(tester);
      final controller = richBodyController(tester)!;
      const range = TextSelection(baseOffset: 6, extentOffset: 15);
      controller.updateSelection(range, quill.ChangeSource.local);
      await tester.pump();

      await tester.tap(toolbarKey('Bold'));
      await tester.pump();

      expect(bodyText(tester), 'Hello beautiful world');
      expect(
        opHasAttribute(opContaining(controller, 'beautiful'), 'bold'),
        isTrue,
        reason: 'the selected word was not bolded',
      );
      expect(
        opHasAttribute(opContaining(controller, 'Hello'), 'bold'),
        isFalse,
      );
      expect(
        opHasAttribute(opContaining(controller, 'world'), 'bold'),
        isFalse,
      );
      expect(selection(tester), range);
    });
  });

  group('Q2: a selected span survives a toolbar tap', () {
    testWidgets('a same-tree tap keeps the selection it ran against', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'One line.\nSecond line.',
      );
      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await focusAndRaiseKeyboard(tester);

      final controller = richBodyController(tester)!;

      controller.updateSelection(
        const TextSelection(baseOffset: 4, extentOffset: 8),
        quill.ChangeSource.local,
      );
      await tester.pump();
      expect(selection(tester).baseOffset, 4);
      expect(selection(tester).extentOffset, 8);

      await tester.tap(toolbarKey('Bulleted list'));
      await tester.pump();

      final after = selection(tester);
      expect(after.baseOffset, 4);
      expect(after.extentOffset, 8);
      expect(after.isCollapsed, isFalse);
      expect(
        controller.document.toPlainText().substring(after.start, after.end),
        'line',
        reason: 'the selection must still cover the words it covered',
      );
    });

    testWidgets('a tap that opens a modal keeps it too', (tester) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'One line.\nSecond line.',
      );
      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await focusAndRaiseKeyboard(tester);

      final controller = richBodyController(tester)!;
      controller.updateSelection(
        const TextSelection(baseOffset: 4, extentOffset: 8),
        quill.ChangeSource.local,
      );
      await tester.pump();

      await tester.tap(find.byTooltip('More note actions'));
      await tester.pumpAndSettle();
      expect(selection(tester).baseOffset, 4);
      expect(selection(tester).extentOffset, 8);

      expect(find.text('Delete note'), findsOneWidget);
      await tester.tapAt(const Offset(200, 700));
      await tester.pumpAndSettle();
    });
  });

  group('Q4: there is no second editing toolbar', () {
    testWidgets('a long press raises no selection toolbar of its own', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'The spare key is under the third flowerpot.',
      );
      await pumpApp(tester, database, initialLocation: '/notes/probe');

      richBodyEditor(tester)!.focusNode.requestFocus();
      await tester.pump();

      await tester.longPressAt(
        tester.getTopLeft(editorBodyField()) + const Offset(40, 12),
      );
      await tester.pumpAndSettle();

      expect(
        richBodyController(tester)!.selection.isCollapsed,
        isFalse,
        reason: 'the long press must have selected something to test with',
      );
      for (final label in const ['Cut', 'Copy', 'Paste', 'Select all']) {
        expect(
          find.text(label, skipOffstage: false),
          findsNothing,
          reason:
              'a "$label" key means Quill\'s own selection toolbar is drawn '
              'over the note, which is the second editing toolbar the brief '
              'forbids',
        );
      }
      expect(
        find.byType(TextSelectionToolbar, skipOffstage: false),
        findsNothing,
        reason: 'the platform selection toolbar is drawn over the note',
      );
    });
  });

  group('the two list keys are the document\'s attributes', () {
    test('the keys speak Quill\'s list attribute, not a text marker', () {
      expect(
        BlockMarker.values.map((marker) => marker.listAttribute.value).toList(),
        ['bullet', 'ordered'],
      );
    });
  });

  group('the list keys light, and a second press takes the list away', () {
    quill.Line lineAt(quill.QuillController controller) {
      final first = controller.selection.start;
      var line = documentLines(controller.document).first;
      for (final candidate in documentLines(controller.document)) {
        if (candidate.documentOffset <= first) line = candidate;
      }
      return line;
    }

    Future<void> listLightsOnTheSecondLine(
      WidgetTester tester, {
      required String name,
      required String attribute,
      required String id,
      required String body,
      required int caret,
    }) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await openNote(tester, database, id: id, body: body);
      await focusAndRaiseKeyboard(tester);
      final controller = richBodyController(tester)!;
      controller.updateSelection(
        TextSelection.collapsed(offset: caret),
        quill.ChangeSource.local,
      );
      await tester.pump();
      expect(
        keyActive(tester, name),
        isFalse,
        reason: 'nothing is listed before the tap',
      );
      expect(_listOfLine(lineAt(controller)), isNull);
      final before = controller.document.toPlainText();

      await tester.tap(toolbarKey(name));
      await tester.pump();

      expect(
        keyActive(tester, name),
        isTrue,
        reason:
            'the attribute the "$name" key set on the second line is not '
            'being read back as active',
      );
      expect(
        _listOfLine(lineAt(controller)),
        attribute,
        reason: 'the key must set the list attribute on the caret\'s line',
      );
      expect(
        controller.document.toPlainText(),
        before,
        reason: 'the command must insert no marker text at all',
      );
      expect(
        controller.selection.start,
        caret,
        reason: 'an attribute change moves no character, so the caret stays',
      );

      controller.updateSelection(
        const TextSelection.collapsed(offset: 0),
        quill.ChangeSource.local,
      );
      await tester.pump();
      expect(
        keyActive(tester, name),
        isFalse,
        reason: 'the key claims a list on a line that has none',
      );
      controller.updateSelection(
        TextSelection.collapsed(offset: caret),
        quill.ChangeSource.local,
      );
      await tester.pump();
      expect(keyActive(tester, name), isTrue);
    }

    testWidgets(
      'a bullet made from the bar lights its key on the second line',
      (tester) => listLightsOnTheSecondLine(
        tester,
        name: 'Bulleted list',
        attribute: 'bullet',
        id: 'line-two-bullet',
        body: 'a\nb\n',
        caret: 2,
      ),
    );

    testWidgets(
      'a number made from the bar lights its key on the second line',
      (tester) => listLightsOnTheSecondLine(
        tester,
        name: 'Numbered list',
        attribute: 'ordered',
        id: 'line-two-number',
        body: 'a\nb\n',
        caret: 2,
      ),
    );

    testWidgets(
      'a list made on a later line keeps the line\'s words',
      (tester) => listLightsOnTheSecondLine(
        tester,
        name: 'Bulleted list',
        attribute: 'bullet',
        id: 'line-two-words',
        body: 'First line.\nSecond line.\n',
        caret: 12,
      ),
    );

    Future<void> secondPressRemovesTheMarker(
      WidgetTester tester, {
      required String name,
      required String id,
    }) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await openNote(
        tester,
        database,
        id: id,
        body: 'First line.\nSecond line.\n',
      );
      await focusAndRaiseKeyboard(tester);
      final controller = richBodyController(tester)!;
      controller.updateSelection(
        const TextSelection.collapsed(offset: 12),
        quill.ChangeSource.local,
      );
      await tester.pump();

      await tester.tap(toolbarKey(name));
      await tester.pump();
      expect(keyActive(tester, name), isTrue);
      expect(_listOfLine(lineAt(controller)), isNotNull);

      await tester.tap(toolbarKey(name));
      await tester.pump();
      expect(
        keyActive(tester, name),
        isFalse,
        reason: 'the second press must take the list away, and the key out',
      );
      expect(
        _listOfLine(lineAt(controller)),
        isNull,
        reason: 'the second press clears the attribute the first one set',
      );
      expect(
        controller.document.toPlainText(),
        'First line.\nSecond line.\n',
        reason: 'an attribute change removes no characters',
      );
      expect(
        controller.selection.start,
        12,
        reason: 'the caret must stay with the word it was on',
      );
    }

    testWidgets(
      'a second press removes the bullet the bar wrote',
      (tester) => secondPressRemovesTheMarker(
        tester,
        name: 'Bulleted list',
        id: 'toggle-text-bullet',
      ),
    );

    testWidgets(
      'a second press removes the number the bar wrote',
      (tester) => secondPressRemovesTheMarker(
        tester,
        name: 'Numbered list',
        id: 'toggle-text-number',
      ),
    );

    testWidgets('a selection keeps its words across an apply and a remove', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await openNote(
        tester,
        database,
        id: 'toggle-span',
        body: 'alpha bravo\n',
      );
      await focusAndRaiseKeyboard(tester);
      final controller = richBodyController(tester)!;
      controller.updateSelection(
        const TextSelection(baseOffset: 6, extentOffset: 11),
        quill.ChangeSource.local,
      );
      await tester.pump();

      String selected() => controller.document.toPlainText().substring(
        controller.selection.start,
        controller.selection.end,
      );

      await tester.tap(toolbarKey('Bulleted list'));
      await tester.pump();
      expect(selected(), 'bravo');
      expect(keyActive(tester, 'Bulleted list'), isTrue);

      await tester.tap(toolbarKey('Bulleted list'));
      await tester.pump();
      expect(selected(), 'bravo', reason: 'removal must not move the context');
      expect(keyActive(tester, 'Bulleted list'), isFalse);
    });

    Future<void> reopenedNoteClearsItsAttribute(
      WidgetTester tester, {
      required String name,
      required String attribute,
      required String body,
    }) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await openNote(tester, database, id: 'reopened-$attribute', body: body);
      await focusAndRaiseKeyboard(tester);
      final controller = richBodyController(tester)!;
      controller.updateSelection(
        const TextSelection.collapsed(offset: 2),
        quill.ChangeSource.local,
      );
      await tester.pump();
      expect(
        _listOfLine(lineAt(controller)),
        attribute,
        reason: 'a reopened note carries its list as a line attribute',
      );
      expect(keyActive(tester, name), isTrue);

      await tester.tap(toolbarKey(name));
      await tester.pump();
      expect(
        _listOfLine(lineAt(controller)),
        isNull,
        reason: 'the second press must clear the `$attribute` attribute',
      );
      expect(
        keyActive(tester, name),
        isFalse,
        reason: 'the key must go out with the attribute',
      );
      expect(
        controller.document.toPlainText(),
        'milk\n',
        reason: 'the words must survive removing the attribute',
      );
    }

    testWidgets(
      'a reopened bullet loses its attribute on the second press',
      (tester) => reopenedNoteClearsItsAttribute(
        tester,
        name: 'Bulleted list',
        attribute: 'bullet',
        body: '- milk\n',
      ),
    );

    testWidgets(
      'a reopened number loses its attribute on the second press',
      (tester) => reopenedNoteClearsItsAttribute(
        tester,
        name: 'Numbered list',
        attribute: 'ordered',
        body: '1. milk\n',
      ),
    );

    testWidgets('another list kind is converted, not stacked', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await openNote(tester, database, id: 'convert', body: '- [ ] task\n');
      await focusAndRaiseKeyboard(tester);
      final controller = richBodyController(tester)!;
      controller.updateSelection(
        const TextSelection.collapsed(offset: 0),
        quill.ChangeSource.local,
      );
      await tester.pump();
      expect(_listOfLine(lineAt(controller)), 'unchecked');
      expect(keyActive(tester, 'Bulleted list'), isFalse);

      await tester.tap(toolbarKey('Bulleted list'));
      await tester.pump();
      expect(
        _listOfLine(lineAt(controller)),
        'bullet',
        reason: 'the boxed line becomes the list the key is pressed for',
      );
      expect(keyActive(tester, 'Bulleted list'), isTrue);
      expect(
        controller.document.toPlainText(),
        'task\n',
        reason: 'the words are unchanged; the representation changed',
      );
    });

    testWidgets('removing a numbered item does not renumber the others', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await openNote(
        tester,
        database,
        id: 'numbers',
        body: '1. first\n2. second\n3. third\n',
      );
      await focusAndRaiseKeyboard(tester);
      final controller = richBodyController(tester)!;

      final lines = documentLines(controller.document);
      controller.updateSelection(
        TextSelection.collapsed(offset: lines[1].documentOffset + 1),
        quill.ChangeSource.local,
      );
      await tester.pump();
      expect(keyActive(tester, 'Numbered list'), isTrue);

      await tester.tap(toolbarKey('Numbered list'));
      await tester.pump();

      final after = documentLines(controller.document);
      expect(
        keyActive(tester, 'Numbered list'),
        isFalse,
        reason: 'the caret is on the item that stopped being a list item',
      );
      expect(_listOfLine(after[0]), 'ordered');
      expect(
        _listOfLine(after[1]),
        isNull,
        reason: 'only the item the caret was on is unlisted',
      );
      expect(
        controller.document.toPlainText(),
        'first\nsecond\nthird\n',
        reason:
            'the numbers are attributes, not text: nothing is renumbered or '
            'rewritten for the other items',
      );
    });

    testWidgets('the first list on an empty note lights its key', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await openNote(tester, database, id: 'blank', body: '\n');
      await focusAndRaiseKeyboard(tester);
      final controller = richBodyController(tester)!;
      controller.updateSelection(
        const TextSelection.collapsed(offset: 0),
        quill.ChangeSource.local,
      );
      await tester.pump();

      await tester.tap(toolbarKey('Bulleted list'));
      await tester.pump();
      expect(
        controller.document.toPlainText(),
        '\n',
        reason: 'a blank line stays blank; the bullet is the attribute',
      );
      expect(_listOfLine(lineAt(controller)), 'bullet');
      expect(keyActive(tester, 'Bulleted list'), isTrue);

      await tester.tap(toolbarKey('Bulleted list'));
      await tester.pump();
      expect(controller.document.toPlainText(), '\n');
      expect(_listOfLine(lineAt(controller)), isNull);
      expect(keyActive(tester, 'Bulleted list'), isFalse);
    });
  });
}
