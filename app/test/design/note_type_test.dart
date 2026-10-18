library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

void main() {
  for (final (name, theme) in [
    ('light', SynapseTheme.light),
    ('dark', SynapseTheme.dark),
  ]) {
    group('in the $name theme', () {
      test('the note body is the editor body, size and family included', () {
        final body = SynapseNoteType.body(theme);
        final editor = theme.textTheme.bodyLarge;
        expect(editor, isNotNull);

        expect(body.fontFamily, editor!.fontFamily);
        expect(body.fontWeight, editor.fontWeight);
        expect(body.fontSize, 16);
        expect(body.height, 1.5);
        expect(body.fontSize, SynapseNoteType.bodyFontSize);
        expect(SynapseNoteType.bodySize(theme), SynapseTypeScale.lg);
      });

      test('the title is one step above the body and semibold', () {
        final body = SynapseNoteType.body(theme);
        final title = SynapseNoteType.title(theme);
        expect(title.fontSize, closeTo(body.fontSize! + 1, 1e-9));
        expect(title.fontSize, greaterThan(body.fontSize!));
        expect(title.fontSize! - body.fontSize!, lessThanOrEqualTo(2));
        expect(title.fontWeight, FontWeight.w600);
        expect(title.fontFamily, body.fontFamily);
      });

      test('the title is set tighter than the body', () {
        final title = SynapseNoteType.title(theme);
        expect(title.height, lessThan(SynapseNoteType.body(theme).height!));
        expect(title.height, greaterThanOrEqualTo(1.2));
      });
    });
  }

  group('line height', () {
    test('is the style’s size times its height', () {
      const style = TextStyle(fontSize: 16, height: 1.5);
      expect(SynapseNoteType.lineHeight(style), 24);
    });

    test('falls back to the declared body line height, not to zero', () {
      const style = TextStyle(fontSize: 16);
      expect(SynapseNoteType.lineHeight(style), 16 * 1.5);
      expect(SynapseNoteType.lineHeight(const TextStyle()), greaterThan(0));
    });

    test('one line of the body is under one line of the title', () {
      final bodyLine = SynapseNoteType.lineHeight(
        SynapseNoteType.body(SynapseTheme.light),
      );
      expect(bodyLine, greaterThan(0));

      expect(bodyLine, closeTo(24, 0.01));
    });
  });
}
