library;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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

RenderEditable bodyRenderEditable(WidgetTester tester, String body) {
  RenderEditable? found;
  void visit(RenderObject node) {
    if (found != null) return;
    if (node is RenderEditable && node.text?.toPlainText() == body) {
      found = node;
      return;
    }
    node.visitChildren(visit);
  }

  visit(tester.binding.renderViews.first);
  if (found == null) {
    throw StateError('no RenderEditable holding the note body was found');
  }
  return found!;
}

Rect caretRect(WidgetTester tester, String body) {
  final editable = bodyRenderEditable(tester, body);
  final selection = editable.selection;
  if (selection == null) {
    throw StateError('the body field holds no selection to draw a caret for');
  }
  final local = editable.getLocalRectForCaret(selection.extent);
  return MatrixUtils.transformRect(editable.getTransformTo(null), local);
}

Future<void> focusBodyAtEnd(WidgetTester tester, String body) async {
  await tester.tap(editorBodyField());
  await tester.pump();
  final controller = tester.widget<TextField>(editorBodyField()).controller!;
  controller.selection = TextSelection.collapsed(offset: body.length);
  await tester.pump();
}

Future<void> focusBodyAtStart(WidgetTester tester) async {
  await tester.tap(editorBodyField());
  await tester.pump();
  final controller = tester.widget<TextField>(editorBodyField()).controller!;
  controller.selection = const TextSelection.collapsed(offset: 0);
  await tester.pump();
}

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
      greaterThanOrEqualTo(SynapseSizing.barLg),
      reason:
          'the body field must keep at least a bar of height above the '
          'keyboard, not collapse to ${field.height}',
    );

    final caret = caretRect(tester, body);
    expect(
      caret.bottom,
      lessThanOrEqualTo(_visibleBottom),
      reason:
          'the caret must be above the keyboard; it ends at ${caret.bottom} '
          'and the keyboard starts at $_visibleBottom',
    );
  });

  testWidgets('a note long enough to scroll keeps the caret visible', (
    tester,
  ) async {
    usePhoneScreen(tester);

    final body = List.generate(
      40,
      (i) => 'Line ${i + 1} of a note that is far too long to fit.',
    ).join('\n');

    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(database, id: 'long', title: 'Long note', body: body);

    await pumpApp(tester, database, initialLocation: '/notes/long');
    await focusBodyAtEnd(tester, body);
    await setKeyboard(tester, up: true);

    final field = bodyFieldRect(tester);
    expect(
      field.bottom,
      lessThanOrEqualTo(_visibleBottom),
      reason: 'the body field must not reach behind the keyboard',
    );

    final caret = caretRect(tester, body);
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
  });

  testWidgets('dismissing the keyboard leaves the field where it was', (
    tester,
  ) async {
    usePhoneScreen(tester);
    final body = List.generate(
      40,
      (i) => 'Line ${i + 1} of a note that is far too long to fit.',
    ).join('\n');

    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(database, id: 'long', title: 'Long note', body: body);

    await pumpApp(tester, database, initialLocation: '/notes/long');
    await focusBodyAtStart(tester);

    final before = bodyFieldRect(tester).top;
    await setKeyboard(tester, up: true);
    await setKeyboard(tester, up: false);
    final after = bodyFieldRect(tester).top;

    expect(
      after,
      before,
      reason:
          'the editor must not jump when the keyboard comes and goes; the field '
          'started at $before and came back to $after',
    );
  });
}
