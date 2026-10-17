library;

import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/note_body_projection.dart';

import 'notes_flow_test.dart' show seedNote;
import 'support/test_harness.dart';

typedef Apply = void Function(quill.QuillController controller);

final class Case {
  const Case({
    required this.label,
    required this.before,
    required this.after,
    required this.words,
    this.apply,
    this.lineStyles = const [{}],
    this.inlineStyles = const [
      [<String>{}],
    ],
    this.embeds = const [],
  });

  final String before;

  final String after;

  final Apply? apply;

  final List<Map<String, Object?>> lineStyles;

  final List<List<Set<String>>> inlineStyles;

  final String words;

  final List<String> embeds;

  final String label;
}

const Set<String> _inlineKeys = {'bold', 'italic', 'code'};

const Set<String> _lineKeys = {'header', 'list'};

List<Map<String, Object?>> _lineStyles(quill.Document document) => [
  for (final line in documentLines(document))
    {
      for (final entry in (line.style.toJson() ?? const {}).entries)
        if (_lineKeys.contains(entry.key)) entry.key: entry.value,
    },
];

List<List<Set<String>>> _inlineStyles(quill.Document document) => [
  for (final line in documentLines(document))
    [
      for (final child in line.children)
        if (child is quill.QuillText)
          {
            for (final entry in (child.style.toJson() ?? const {}).entries)
              if (_inlineKeys.contains(entry.key)) entry.key,
          },
    ],
];

String _words(quill.Document document) => [
  for (final line in documentLines(document))
    line.children
        .whereType<quill.QuillText>()
        .map((child) => child.value)
        .join(),
].join('\n').trimRight();

List<String> _embeds(quill.Document document) => [
  for (final line in documentLines(document))
    for (final child in line.children)
      if (child is quill.Embed) '${child.value.data}',
];

void matrix(Case testCase) {
  test(testCase.label, () async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(
      database,
      id: 'matrix',
      title: 'Matrix',
      body: testCase.before,
    );

    final body = RichTextBody.fromSource(testCase.before);
    addTearDown(body.dispose);
    testCase.apply?.call(body.controller);

    final saved = body.markdown();
    await seedNote(database, id: 'matrix', title: 'Matrix', body: saved);

    final row = await database.noteById('matrix');
    expect(row, isNotNull, reason: 'the save did not write a row');
    final stored = row!.body;
    expect(stored, testCase.after, reason: 'stored row for ${testCase.label}');

    final reopened = RichTextBody.fromSource(stored);
    addTearDown(reopened.dispose);
    expect(
      _lineStyles(reopened.controller.document),
      testCase.lineStyles,
      reason: 'reopened block attributes for ${testCase.label}',
    );
    expect(
      _inlineStyles(reopened.controller.document),
      testCase.inlineStyles,
      reason: 'reopened inline attributes for ${testCase.label}',
    );
    expect(
      _words(reopened.controller.document),
      testCase.words,
      reason: 'reopened words for ${testCase.label}',
    );
    expect(
      _embeds(reopened.controller.document),
      testCase.embeds,
      reason: 'reopened embeds for ${testCase.label}',
    );

    expect(
      reopened.markdown(),
      stored,
      reason: 'saving the reopened note changed it (${testCase.label})',
    );
  });
}

void main() {
  group('one inline attribute', () {
    matrix(
      const Case(
        label: 'bold',
        before: 'milk\n',
        apply: _bold,
        after: '**milk**\n',
        words: 'milk',
        inlineStyles: [
          [
            {'bold'},
          ],
        ],
      ),
    );
    matrix(
      const Case(
        label: 'italic',
        before: 'milk\n',
        apply: _italic,
        after: '*milk*\n',
        words: 'milk',
        inlineStyles: [
          [
            {'italic'},
          ],
        ],
      ),
    );
    matrix(
      const Case(
        label: 'inline code',
        before: 'milk\n',
        apply: _code,
        after: '`milk`\n',
        words: 'milk',
        inlineStyles: [
          [
            {'code'},
          ],
        ],
      ),
    );
  });

  group('two or three inline attributes on one run', () {
    matrix(
      const Case(
        label: 'bold + italic',
        before: 'milk\n',
        apply: _boldItalic,
        after: '***milk***\n',
        words: 'milk',
        inlineStyles: [
          [
            {'bold', 'italic'},
          ],
        ],
      ),
    );
    matrix(
      const Case(
        label: 'bold + code',
        before: 'milk\n',
        apply: _boldCode,
        after: '**`milk`**\n',
        words: 'milk',
        inlineStyles: [
          [
            {'bold', 'code'},
          ],
        ],
      ),
    );
    matrix(
      const Case(
        label: 'italic + code',
        before: 'milk\n',
        apply: _italicCode,
        after: '*`milk`*\n',
        words: 'milk',
        inlineStyles: [
          [
            {'italic', 'code'},
          ],
        ],
      ),
    );
    matrix(
      const Case(
        label: 'bold + italic + code',
        before: 'milk\n',
        apply: _allThree,
        after: '***`milk`***\n',
        words: 'milk',
        inlineStyles: [
          [
            {'bold', 'italic', 'code'},
          ],
        ],
      ),
    );
  });

  group('headings: each level, with and without bold', () {
    for (final level in const [1, 2, 3, 4, 5, 6]) {
      matrix(
        Case(
          label: 'heading $level',
          before: 'milk\n',
          apply: (controller) => _heading(controller, level),
          after: '${'#' * level} milk\n',
          words: 'milk',
          lineStyles: [
            {'header': level},
          ],
        ),
      );
      matrix(
        Case(
          label: 'heading $level with bold',
          before: 'milk\n',
          apply: (controller) {
            _heading(controller, level);
            _bold(controller);
          },
          after: '${'#' * level} **milk**\n',
          words: 'milk',
          lineStyles: [
            {'header': level},
          ],
          inlineStyles: [
            [
              {'bold'},
            ],
          ],
        ),
      );
    }
  });

  group('lists', () {
    matrix(
      const Case(
        label: 'bulleted item',
        before: 'milk\n',
        apply: _bulleted,
        after: '- milk\n',
        words: 'milk',
        lineStyles: [
          {'list': 'bullet'},
        ],
      ),
    );
    matrix(
      const Case(
        label: 'bulleted item with bold',
        before: 'milk\n',
        apply: _bulletedBold,
        after: '- **milk**\n',
        words: 'milk',
        lineStyles: [
          {'list': 'bullet'},
        ],
        inlineStyles: [
          [
            {'bold'},
          ],
        ],
      ),
    );
    matrix(
      const Case(
        label: 'numbered item',
        before: 'milk\n',
        apply: _numbered,
        after: '1. milk\n',
        words: 'milk',
        lineStyles: [
          {'list': 'ordered'},
        ],
      ),
    );
    matrix(
      const Case(
        label: 'numbered item with italic',
        before: 'milk\n',
        apply: _numberedItalic,
        after: '1. *milk*\n',
        words: 'milk',
        lineStyles: [
          {'list': 'ordered'},
        ],
        inlineStyles: [
          [
            {'italic'},
          ],
        ],
      ),
    );
    matrix(
      const Case(
        label: 'checklist item, unchecked',
        before: 'milk\n',
        apply: _unchecked,
        after: '- [ ] milk\n',
        words: 'milk',
        lineStyles: [
          {'list': 'unchecked'},
        ],
      ),
    );
    matrix(
      const Case(
        label: 'checklist item, checked',
        before: 'milk\n',
        apply: _checked,
        after: '- [x] milk\n',
        words: 'milk',
        lineStyles: [
          {'list': 'checked'},
        ],
      ),
    );
    matrix(
      const Case(
        label: 'checklist item, checked and bold',
        before: 'milk\n',
        apply: _checkedBold,
        after: '- [x] **milk**\n',
        words: 'milk',
        lineStyles: [
          {'list': 'checked'},
        ],
        inlineStyles: [
          [
            {'bold'},
          ],
        ],
      ),
    );
  });

  group('whole notes, opened and saved untouched', () {
    matrix(
      const Case(
        label: 'two paragraphs with different block styles',
        before: '## head\n\n- item\n',
        after: '## head\n\n- item\n',
        words: 'head\nitem',
        lineStyles: [
          {'header': 2},
          {'list': 'bullet'},
        ],
        inlineStyles: [
          [<String>{}],
          [<String>{}],
        ],
      ),
    );
    matrix(
      const Case(
        label: 'plain text beside formatted text',
        before: 'plain **bold** tail\n',
        after: 'plain **bold** tail\n',
        words: 'plain bold tail',
        inlineStyles: [
          [
            {},
            {'bold'},
            {},
          ],
        ],
      ),
    );
    matrix(
      const Case(
        label: 'formatting at the very start and the very end',
        before: '**start** mid *end*\n',
        after: '**start** mid *end*\n',
        words: 'start mid end',
        inlineStyles: [
          [
            {'bold'},
            {},
            {'italic'},
          ],
        ],
      ),
    );
    matrix(
      const Case(
        label: 'an image marker beside formatted text',
        before: '**look** here\n\n![image](synapse-attachment:abc)\n',
        after: '**look** here\n\n![image](synapse-attachment:abc)\n',
        words: 'look here',
        lineStyles: [{}, {}],
        inlineStyles: [
          [
            {'bold'},
            {},
          ],
          [],
        ],
        embeds: ['abc'],
      ),
    );
  });

  group('a note created in this session', () {
    matrix(
      const Case(
        label: 'typed and then bold + italic',
        before: '',
        apply: _typedBoldItalic,
        after: '***milk***\n',
        words: 'milk',
        inlineStyles: [
          [
            {'bold', 'italic'},
          ],
        ],
      ),
    );
    matrix(
      const Case(
        label: 'typed and then all three',
        before: '',
        apply: _typedAllThree,
        after: '***`milk`***\n',
        words: 'milk',
        inlineStyles: [
          [
            {'bold', 'italic', 'code'},
          ],
        ],
      ),
    );
  });

  group('attributes the grammar has no spelling for', () {
    matrix(
      const Case(
        label: 'underline cannot persist',
        before: 'milk\n',
        apply: _underline,
        after: 'milk\n',
        words: 'milk',
      ),
    );
    matrix(
      const Case(
        label: 'strikethrough cannot persist',
        before: 'milk\n',
        apply: _strike,
        after: 'milk\n',
        words: 'milk',
      ),
    );
  });
}

void _formatWord(
  quill.QuillController controller,
  List<quill.Attribute<Object?>> attributes, {
  int at = 0,
}) {
  for (final attribute in attributes) {
    controller.formatText(at, 4, attribute);
  }
}

void _heading(quill.QuillController controller, int level) {
  final line = documentLines(controller.document).first;
  controller.formatText(
    line.documentOffset + line.length - 1,
    1,
    switch (level) {
      1 => quill.Attribute.h1,
      2 => quill.Attribute.h2,
      3 => quill.Attribute.h3,
      4 => quill.Attribute.h4,
      5 => quill.Attribute.h5,
      _ => quill.Attribute.h6,
    },
  );
}

void _bold(quill.QuillController controller) =>
    _formatWord(controller, [quill.Attribute.bold]);
void _italic(quill.QuillController controller) =>
    _formatWord(controller, [quill.Attribute.italic]);
void _code(quill.QuillController controller) =>
    _formatWord(controller, [quill.Attribute.inlineCode]);
void _boldItalic(quill.QuillController controller) =>
    _formatWord(controller, [quill.Attribute.bold, quill.Attribute.italic]);
void _boldCode(quill.QuillController controller) =>
    _formatWord(controller, [quill.Attribute.bold, quill.Attribute.inlineCode]);
void _italicCode(quill.QuillController controller) => _formatWord(controller, [
  quill.Attribute.italic,
  quill.Attribute.inlineCode,
]);
void _allThree(quill.QuillController controller) => _formatWord(controller, [
  quill.Attribute.bold,
  quill.Attribute.italic,
  quill.Attribute.inlineCode,
]);
void _underline(quill.QuillController controller) =>
    _formatWord(controller, [quill.Attribute.underline]);
void _strike(quill.QuillController controller) =>
    _formatWord(controller, [quill.Attribute.strikeThrough]);

void _insertMarker(quill.QuillController controller, String marker) =>
    controller.document.insert(0, marker);

void _bulleted(quill.QuillController controller) =>
    _insertMarker(controller, '- ');
void _numbered(quill.QuillController controller) =>
    _insertMarker(controller, '1. ');
void _bulletedBold(quill.QuillController controller) {
  _bulleted(controller);
  _formatWord(controller, [quill.Attribute.bold], at: 2);
}

void _numberedItalic(quill.QuillController controller) {
  _numbered(controller);
  _formatWord(controller, [quill.Attribute.italic], at: 3);
}

void _setBox(quill.QuillController controller, bool checked) {
  final line = documentLines(controller.document).first;
  controller.formatText(
    line.documentOffset + line.length - 1,
    0,
    checked ? quill.Attribute.checked : quill.Attribute.unchecked,
  );
}

void _unchecked(quill.QuillController controller) => _setBox(controller, false);
void _checked(quill.QuillController controller) => _setBox(controller, true);
void _checkedBold(quill.QuillController controller) {
  _setBox(controller, true);
  _formatWord(controller, [quill.Attribute.bold]);
}

void _typedBoldItalic(quill.QuillController controller) {
  controller.document.insert(0, 'milk');
  _formatWord(controller, [quill.Attribute.bold, quill.Attribute.italic]);
}

void _typedAllThree(quill.QuillController controller) {
  controller.document.insert(0, 'milk');
  _allThree(controller);
}
