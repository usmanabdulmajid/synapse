library;

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/note_body_projection.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/presentation/editor/note_editing_toolbar.dart';
import 'package:synapse_app/presentation/editor/note_editor_screen.dart';
import 'package:synapse_app/presentation/notebook/note_tag_picker.dart';

import 'notes_flow_test.dart' show editorBodyField, seedNote;
import 'note_editor_keyboard_inset_test.dart' show setKeyboard, usePhoneScreen;
import 'support/accessibility.dart';
import 'support/note_body.dart';
import 'support/test_harness.dart';

const double _keyboardHeight = 300;

const double _phoneWidth = 390;
const double _phoneHeight = 780;

const double _visibleBottom = _phoneHeight - _keyboardHeight;

const List<String> _keyNames = [
  'Bold',
  'Italic',
  'Code',
  'Heading',
  'Bulleted list',
  'Numbered list',
  'Checklist',
  'Image',
  'Tags',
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

      final before = tester.getRect(toolbarKey('Tags'));
      expect(
        before.center.dx,
        greaterThan(bar.right),
        reason:
            'Tags is already reachable at ${before.center.dx}, so this test '
            'is not measuring a scroll',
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

      final after = tester.getRect(toolbarKey('Tags'));
      expect(
        after.center.dx,
        lessThanOrEqualTo(bar.right),
        reason:
            'Tags is still off the bar after scrolling: its centre is at '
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

  group('the nine actions', () {
    testWidgets('all nine are drawn, named, reachable and ≥48 dp', (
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
        richBodyController(tester)!.document.toPlainText(),
        '- One line.\nSecond line.\n',
        reason: 'the bulleted-list key writes the projection\'s own bullet',
      );

      await tester.tap(toolbarKey('Checklist'));
      await tester.pump();

      expect(
        richBodyController(tester)!.document.toPlainText(),
        '- One line.\nSecond line.\n',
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
      expect(after.baseOffset, 6);
      expect(after.extentOffset, 10);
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

  group('the marker rule', () {
    test('a marker goes at the line start and the selection moves with it', () {
      const text = 'alpha\nbeta\ngamma';
      final change = outlineSelection(
        text: text,
        selection: const TextSelection(baseOffset: 7, extentOffset: 9),
        marker: BlockMarker.bulleted,
      );
      final after = text.replaceRange(
        change.start,
        change.end,
        change.replacement,
      );
      expect(after, 'alpha\n- beta\ngamma');
      expect(change.selection.baseOffset, 9);
      expect(change.selection.extentOffset, 11);

      expect(after.substring(9, 11), 'et');
      expect(after.substring(7, 9), ' b');
    });

    test('the checklist is a line attribute, so it has no marker', () {
      expect(BlockMarker.values.map((marker) => marker.prefix).toList(), [
        '- ',
        '1. ',
      ]);
    });

    test('a selection spanning lines marks the line it starts on', () {
      final change = outlineSelection(
        text: 'alpha\nbeta',
        selection: const TextSelection(baseOffset: 2, extentOffset: 9),
        marker: BlockMarker.bulleted,
      );
      expect(change.start, 0);
      expect(change.replacement, '- ');
    });
  });
}
