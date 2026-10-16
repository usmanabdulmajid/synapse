library;

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/presentation/editor/note_editor_screen.dart';

Finder editorBodyField() => find.byKey(noteBodyField);

quill.QuillEditor? richBodyEditor(WidgetTester tester) {
  final found = find.descendant(
    of: editorBodyField(),
    matching: find.byType(quill.QuillEditor),
  );
  if (found.evaluate().isEmpty) return null;
  return tester.widget<quill.QuillEditor>(found);
}

quill.QuillController? richBodyController(WidgetTester tester) =>
    richBodyEditor(tester)?.controller;

String bodyText(WidgetTester tester) {
  final controller = richBodyController(tester);
  if (controller != null) {
    return controller.document.toPlainText().trimRight();
  }
  return tester
      .widget<TextField>(
        find.descendant(
          of: editorBodyField(),
          matching: find.byType(TextField),
        ),
      )
      .controller!
      .text;
}

Future<void> typeBody(WidgetTester tester, String text) async {
  final controller = richBodyController(tester);
  if (controller == null) {
    await tester.enterText(
      find.descendant(of: editorBodyField(), matching: find.byType(TextField)),
      text,
    );
    return;
  }
  controller.replaceText(
    0,
    controller.document.length - 1,
    text,
    TextSelection.collapsed(offset: text.length),
  );
  await tester.pump();

  final written = controller.document.toPlainText().trimRight();
  if (written != text) {
    throw StateError(
      'typeBody did not reach the document: asked for "$text", '
      'the editor holds "$written"',
    );
  }
}
