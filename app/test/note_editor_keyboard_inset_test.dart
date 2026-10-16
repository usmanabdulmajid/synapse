library;

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

import 'notes_flow_test.dart' show editorBodyField, seedNote;
import 'support/test_harness.dart';

const double _dpr = 3;

const double _phoneWidth = 390;
const double _phoneHeight = 780;

const double _keyboardHeight = 300;

const double _visibleBottom = _phoneHeight - _keyboardHeight;

void usePhoneScreen(WidgetTester tester) {
  tester.view.devicePixelRatio = _dpr;
  tester.view.physicalSize = const Size(
    _phoneWidth * _dpr,
    _phoneHeight * _dpr,
  );
  addTearDown(tester.view.reset);
}

Future<void> setKeyboard(WidgetTester tester, {required bool up}) async {
  tester.view.viewInsets = FakeViewPadding(
    bottom: up ? _keyboardHeight * _dpr : 0,
  );
  await tester.pumpAndSettle();
}

Rect bodyFieldRect(WidgetTester tester) => tester.getRect(editorBodyField());

ScrollPosition pagePosition(WidgetTester tester) =>
    Scrollable.of(tester.element(editorBodyField())).position;

quill.QuillEditor bodyEditor(WidgetTester tester) =>
    tester.widget<quill.QuillEditor>(
      find.descendant(
        of: editorBodyField(),
        matching: find.byType(quill.QuillEditor),
      ),
    );

quill.EditorState bodyEditorState(WidgetTester tester) =>
    tester.state<quill.EditorState>(
      find.descendant(
        of: editorBodyField(),
        matching: find.byType(quill.QuillRawEditor),
      ),
    );

quill.QuillController bodyController(WidgetTester tester) =>
    bodyEditor(tester).controller;

Rect caretRect(WidgetTester tester) {
  final state = bodyEditorState(tester);
  final selection = bodyController(tester).selection;
  if (!selection.isValid) {
    throw StateError('the body field holds no selection to draw a caret for');
  }
  final render = state.renderEditor;
  final local = render.getLocalRectForCaret(selection.extent);

  final origin = tester.getTopLeft(find.byType(quill.QuillRawEditor));
  return MatrixUtils.transformRect(
    Matrix4.translationValues(origin.dx, origin.dy, 0),
    local,
  );
}

Future<void> focusBodyAtEnd(WidgetTester tester, String body) async {
  await focusBody(tester);
  final controller = bodyController(tester);
  controller.updateSelection(
    TextSelection.collapsed(offset: controller.document.length - 1),
    quill.ChangeSource.local,
  );
  await tester.pump();
}

Future<void> focusBody(WidgetTester tester) async {
  bodyEditor(tester).focusNode.requestFocus();
  await tester.pump();
}

Future<void> focusBodyAtStart(WidgetTester tester) async {
  await focusBody(tester);
  bodyController(tester).updateSelection(
    const TextSelection.collapsed(offset: 0),
    quill.ChangeSource.local,
  );
  await tester.pump();
}

String longNote() => List.generate(
  40,
  (i) => 'Line ${i + 1} of a note that is far too long to fit.',
).join('\n');

void main() {
  testWidgets('a short note stays visible above the keyboard', (tester) async {
    usePhoneScreen(tester);
    const body = 'Milk, eggs, bread.';

    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(database, id: 'short', title: 'Short note', body: body);

    await pumpApp(tester, database, initialLocation: '/notes/short');
    expect(editorBodyField(), findsOneWidget);
    await focusBodyAtEnd(tester, body);
    await setKeyboard(tester, up: true);

    final field = bodyFieldRect(tester);
    expect(
      field.bottom,
      lessThanOrEqualTo(_visibleBottom),
      reason:
          'the body field must not reach behind the keyboard; it ends at '
          '${field.bottom} and the keyboard starts at $_visibleBottom',
    );

    expect(
      field.height,
      greaterThanOrEqualTo(SynapseSizing.tapTargetMin),
      reason:
          'the body field must keep a tap target of height above the keyboard, '
          'not collapse to ${field.height}',
    );

    final caret = caretRect(tester);
    expect(
      caret.bottom,
      lessThanOrEqualTo(_visibleBottom),
      reason:
          'the caret must be above the keyboard; it ends at ${caret.bottom} '
          'and the keyboard starts at $_visibleBottom',
    );

    expect(
      pagePosition(tester).pixels,
      0,
      reason:
          'a note that fits above the keyboard has nothing to reveal, so the '
          'page must not have moved',
    );
  });

  testWidgets('a long note keeps the caret visible, by moving the page', (
    tester,
  ) async {
    usePhoneScreen(tester);
    final body = longNote();

    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(database, id: 'long', title: 'Long note', body: body);

    await pumpApp(tester, database, initialLocation: '/notes/long');
    await focusBodyAtEnd(tester, body);

    final fieldBefore = bodyFieldRect(tester);
    final caretBefore = caretRect(tester);

    expect(
      caretBefore.bottom,
      greaterThan(_visibleBottom),
      reason:
          'the end of this note starts behind where the keyboard will be, so '
          'there is something for the reveal to do; it ends at '
          '${caretBefore.bottom}',
    );
    expect(pagePosition(tester).pixels, 0);

    await setKeyboard(tester, up: true);

    final field = bodyFieldRect(tester);
    final caret = caretRect(tester);
    expect(
      caret.bottom,
      lessThanOrEqualTo(_visibleBottom),
      reason:
          'the end of a long note must be readable above the keyboard; the '
          'caret ends at ${caret.bottom} and the keyboard starts at '
          '$_visibleBottom',
    );
    expect(
      caret.top,
      greaterThanOrEqualTo(field.top),
      reason: 'the caret must be inside the field, not scrolled off its top',
    );
    expect(
      pagePosition(tester).pixels,
      greaterThan(0),
      reason:
          'the page is the only scrollable with extent, so the page offset is '
          'the evidence that the reveal ran',
    );
    expect(
      field.top,
      lessThan(fieldBefore.top),
      reason:
          "the note's own box has to move with the inset: it was at "
          '${fieldBefore.top} and is now at ${field.top}',
    );
  });

  testWidgets('the caret at the start of a long note is left where it is', (
    tester,
  ) async {
    usePhoneScreen(tester);
    final body = longNote();

    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(database, id: 'long', title: 'Long note', body: body);

    await pumpApp(tester, database, initialLocation: '/notes/long');
    await focusBodyAtStart(tester);
    final caretBefore = caretRect(tester);

    await setKeyboard(tester, up: true);

    final caret = caretRect(tester);
    expect(
      caret.top,
      greaterThanOrEqualTo(0),
      reason:
          'the first line must still be on the screen; it starts at '
          '${caret.top} with the keyboard up, so the page was scrolled past '
          'it',
    );
    expect(
      caret.top,
      lessThan(_visibleBottom),
      reason:
          'the line being read must still be in the visible area, which ends '
          'at $_visibleBottom; it starts at ${caret.top}',
    );
    expect(
      pagePosition(tester).pixels,
      lessThan(pagePosition(tester).maxScrollExtent),
      reason: 'the reader must not be parked at the end of the note',
    );
    expect(
      caretBefore.bottom,
      lessThan(_visibleBottom),
      reason:
          'the first line started above the inset line, so there was '
          'nothing to reveal in the first place',
    );
  });

  testWidgets('dismissing the keyboard leaves the field where it was', (
    tester,
  ) async {
    usePhoneScreen(tester);
    final body = longNote();

    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(database, id: 'long', title: 'Long note', body: body);

    await pumpApp(tester, database, initialLocation: '/notes/long');
    await focusBodyAtEnd(tester, body);

    final before = bodyFieldRect(tester).top;
    await setKeyboard(tester, up: true);

    expect(
      bodyFieldRect(tester).top,
      lessThan(before),
      reason:
          'the keyboard must have lifted the note for the settle to undo it',
    );
    await setKeyboard(tester, up: false);
    final after = bodyFieldRect(tester).top;

    expect(
      after,
      before,
      reason:
          'the editor must not jump when the keyboard comes and goes; the field '
          'started at $before and came back to $after',
    );
    expect(pagePosition(tester).pixels, 0);
  });
}
