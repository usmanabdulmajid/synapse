library;

import 'package:synapse_core/synapse_core.dart';
import 'package:test/test.dart';

typedef Span = InlineMarkdownSpan;

List<MarkdownBlock> parse(String source) =>
    const MarkdownParser().parse(source);

List<String> plain(List<MarkdownBlock> blocks) => [
  for (final block in blocks)
    switch (block) {
      MarkdownHeading(:final spans) => spans.map((span) => span.text).join(),
      MarkdownParagraph(:final spans) => spans.map((span) => span.text).join(),
      MarkdownListItem(:final spans) => spans.map((span) => span.text).join(),
      MarkdownChecklistItem(:final spans) =>
        spans.map((span) => span.text).join(),
      MarkdownCodeBlock(:final code) => code,
      MarkdownImage(:final alt) => alt,
    },
];

List<InlineMarkdownSpan> firstParagraphSpans(String source) {
  final blocks = parse(source);
  expect(
    blocks,
    hasLength(1),
    reason: 'expected one paragraph, got ${plain(blocks)}',
  );
  final block = blocks.single;
  expect(block, isA<MarkdownParagraph>());
  return (block as MarkdownParagraph).spans;
}

void main() {
  group('MarkdownParser', () {
    test('a heading is a block and the hads are not text', () {
      final blocks = parse('# Shopping\n\nmilk');

      expect(blocks, hasLength(2));
      final heading = blocks.first;
      expect(heading, isA<MarkdownHeading>());
      expect((heading as MarkdownHeading).level, 1);
      expect(heading.spans, [const Span('Shopping')]);
      expect(blocks.last, isA<MarkdownParagraph>());
    });

    test('the level is the number of hads, up to six', () {
      expect((parse('### Deep').single as MarkdownHeading).level, 3);
      expect((parse('###### Six').single as MarkdownHeading).level, 6);

      expect(parse('####### Not a heading').single, isA<MarkdownParagraph>());
    });

    test('a hash with no space after it is text', () {
      final blocks = parse('#1 priority');

      expect(blocks.single, isA<MarkdownParagraph>());
      expect(plain(blocks), ['#1 priority']);
    });

    test('a list item is a block, marked ordered or not', () {
      final unordered = parse('- milk\n- eggs');
      expect(unordered, hasLength(2));
      expect(
        unordered.every((block) => block is MarkdownListItem && !block.ordered),
        isTrue,
      );
      expect(plain(unordered), ['milk', 'eggs']);

      final ordered = parse('1. milk\n2. eggs');
      expect(
        ordered.every((block) => block is MarkdownListItem && block.ordered),
        isTrue,
      );
      expect(plain(ordered), ['milk', 'eggs']);
    });

    test('a list marker inside a sentence is text', () {
      expect(plain(parse('5 - 3 is two')), [
        '5 - 3 is two',
      ], reason: 'a dash mid-line must not split a sentence into two blocks');
    });

    group('a checklist item', () {
      test('is a checklist block, not a plain bullet and not a paragraph', () {
        final blocks = parse('- [ ] milk');

        expect(blocks.single, isA<MarkdownChecklistItem>());
        expect((blocks.single as MarkdownChecklistItem).checked, isFalse);
        expect(plain(blocks), ['milk']);
      });

      test('carries its checked state, from x or X but not from a space', () {
        expect(
          (parse('- [x] milk').single as MarkdownChecklistItem).checked,
          isTrue,
        );
        expect(
          (parse('- [X] milk').single as MarkdownChecklistItem).checked,
          isTrue,
          reason: 'the capital spelling is the same state, not a second one',
        );
        expect(
          (parse('* [ ] milk').single as MarkdownChecklistItem).checked,
          isFalse,
          reason: 'the marker is the bullet plus the box, whatever the bullet',
        );
        expect(
          (parse('+ [x] milk').single as MarkdownChecklistItem).checked,
          isTrue,
        );
      });

      test('the box is not text, and the body keeps its inline markup', () {
        final item =
            parse('- [ ] buy **milk**').single as MarkdownChecklistItem;

        expect(item.spans, [
          const Span('buy '),
          const Span('milk', strong: true),
        ]);
      });

      test('an empty box is still a checklist item', () {
        final item = parse('- [ ] ').single as MarkdownChecklistItem;

        expect(item.checked, isFalse);
        expect(item.spans, isEmpty);
      });

      test('a box that is not after a bullet is text', () {
        for (final source in [
          '[ ] not a list',
          '[x] not a list',
          'See [x] in the middle.',
        ]) {
          expect(
            parse(source).single,
            isA<MarkdownParagraph>(),
            reason: '$source is not a bullet and must render as typed',
          );
          expect(plain(parse(source)), [source]);
        }
      });

      test(
        'containsMarkup answers true, so the read view draws a checkbox',
        () {
          expect(containsMarkup('- [ ] milk'), isTrue);
          expect(containsMarkup('- [x] milk'), isTrue);

          expect(containsInlineMarkup('- [ ] milk'), isFalse);
        },
      );

      test('the marker spelling is declared once, and reads both cases', () {
        expect(checklistUncheckedMarker, '[ ]');
        expect(checklistCheckedMarker, '[x]');
        expect(checklistMarkerIn('- [ ] milk'), '[ ]');
        expect(checklistMarkerIn('- [x] milk'), '[x]');
        expect(checklistMarkerIn('- [X] milk'), '[x]');
        expect(checklistMarkerIn('- milk'), isNull);
        expect(checklistMarkerIn('[ ] milk'), isNull);
      });
    });

    test('emphasis and strong are inline spans', () {
      expect(firstParagraphSpans('an *italic* word'), [
        const Span('an '),
        const Span('italic', emphasis: true),
        const Span(' word'),
      ]);

      expect(firstParagraphSpans('a **bold** word'), [
        const Span('a '),
        const Span('bold', strong: true),
        const Span(' word'),
      ]);
    });

    test('a single asterisk with no partner is text', () {
      expect(plain(parse('2 * 3 = 6')), ['2 * 3 = 6']);
      expect(firstParagraphSpans('2 * 3 = 6'), [const Span('2 * 3 = 6')]);
    });

    test('emphasis and strong coexist in one line', () {
      expect(firstParagraphSpans('*a* and **b**'), [
        const Span('a', emphasis: true),
        const Span(' and '),
        const Span('b', strong: true),
      ]);

      expect(firstParagraphSpans('**a** and *b*'), [
        const Span('a', strong: true),
        const Span(' and '),
        const Span('b', emphasis: true),
      ]);
    });

    test('a pair with nothing in it is left as text', () {
      expect(plain(parse('****')), ['****']);
      expect(parse('****').single, isA<MarkdownParagraph>());
      expect(containsInlineMarkup('****'), isFalse);
    });

    test('a spaced pair still pairs', () {
      expect(firstParagraphSpans('a * x * b'), [
        const Span('a '),
        const Span(' x ', emphasis: true),
        const Span(' b'),
      ]);
    });

    test('a leading asterisk and a space is a list item, not emphasis', () {
      final blocks = parse('* *');

      expect(blocks.single, isA<MarkdownListItem>());
      expect(plain(blocks), ['*']);
    });

    test('a run carrying two attributes reads as one span with both', () {
      expect(firstParagraphSpans('a ***both*** word'), [
        const Span('a '),
        const Span('both', strong: true, emphasis: true),
        const Span(' word'),
      ]);
      expect(firstParagraphSpans('a **`code`** word'), [
        const Span('a '),
        const Span('code', strong: true, code: true),
        const Span(' word'),
      ]);
      expect(firstParagraphSpans('a *`code`* word'), [
        const Span('a '),
        const Span('code', emphasis: true, code: true),
        const Span(' word'),
      ]);
      expect(firstParagraphSpans('a ***`code`*** word'), [
        const Span('a '),
        const Span('code', strong: true, emphasis: true, code: true),
        const Span(' word'),
      ]);

      for (final source in const [
        '***both***',
        '**`code`**',
        '*`code`*',
        '***`code`***',
      ]) {
        final span = firstParagraphSpans(source).single;
        final marks = [
          if (span.strong) 'strong',
          if (span.emphasis) 'emphasis',
          if (span.code) 'code',
        ];
        expect(marks, isNotEmpty, reason: '$source lost every attribute');
        expect(span.text, anyOf('both', 'code'));
      }
    });

    test('a content that is not one styled span keeps the plain reading', () {
      expect(firstParagraphSpans('**a *b* c**'), [
        const Span('a *b* c', strong: true),
      ]);
    });

    test('whitespace between two spans is kept, not swallowed', () {
      expect(firstParagraphSpans('**a** *b*'), [
        const Span('a', strong: true),
        const Span(' '),
        const Span('b', emphasis: true),
      ]);
    });

    test('a backslash escape keeps the marker as text', () {
      expect(plain(parse(r'\*not italic\*')), ['*not italic*']);
      expect(firstParagraphSpans(r'\*not italic\*'), [
        const Span('*not italic*'),
      ]);

      expect(plain(parse(r'\# not a heading')), ['# not a heading']);
      expect(parse(r'\# not a heading').single, isA<MarkdownParagraph>());

      expect(plain(parse(r'\- not a list')), ['- not a list']);
      expect(parse(r'\- not a list').single, isA<MarkdownParagraph>());
    });

    test('an inline code span renders its content literally', () {
      expect(firstParagraphSpans('use `*` to italicise'), [
        const Span('use '),
        const Span('*', code: true),
        const Span(' to italicise'),
      ]);

      expect(firstParagraphSpans('`**bold**`'), [
        const Span('**bold**', code: true),
      ]);
    });

    test('a fenced block is literal, markers and all', () {
      final blocks = parse('```\n# not a heading\n* not a list\n```');

      expect(blocks.single, isA<MarkdownCodeBlock>());
      expect(
        (blocks.single as MarkdownCodeBlock).code,
        '# not a heading\n* not a list',
      );
    });

    test('blank lines separate paragraphs and are not text', () {
      final blocks = parse('first\n\nsecond');

      expect(plain(blocks), ['first', 'second']);
    });

    test('lines inside a paragraph are joined with one space', () {
      expect(plain(parse('a soft\nwrapped line')), ['a soft wrapped line']);
    });

    test('plain text is one unmarked paragraph', () {
      const source = 'Buy a descaler for the espresso machine.';

      final blocks = parse(source);

      expect(blocks, hasLength(1));
      expect(firstParagraphSpans(source), [const Span(source)]);
      expect(
        containsMarkup(source),
        isFalse,
        reason:
            'a note with no markup must be recognisable as such, because '
            'that is what keeps its rendering unchanged',
      );
    });

    test('empty and blank sources parse to no blocks', () {
      expect(parse(''), isEmpty);
      expect(parse('   \n\n  '), isEmpty);
    });
  });

  group('containsMarkup', () {
    test('is true for each supported construct', () {
      for (final source in [
        '# Heading',
        '- a list item',
        '- [ ] a checklist item',
        '1. a numbered item',
        'an *italic* word',
        'a **bold** word',
        'a `code span`',
        '```\nfenced\n```',
        r'not \* italic',
      ]) {
        expect(
          containsMarkup(source),
          isTrue,
          reason: '$source carries markup and must be rendered',
        );
      }
    });

    test('is false for text that only looks like markup', () {
      for (final source in [
        'plain words',
        '2 * 3 = 6',
        '#1 priority',
        '5 - 3 is two',
        'under_score',
        'a.b.c',
      ]) {
        expect(
          containsMarkup(source),
          isFalse,
          reason: '$source has no markup, so its rendering must not change',
        );
      }
    });

    test('separates an inline marker from a block one', () {
      expect(containsInlineMarkup('*milk*'), isTrue);
      expect(containsInlineMarkup('a `span`'), isTrue);
      expect(containsInlineMarkup(r'a \* b'), isTrue);

      expect(containsInlineMarkup('- milk'), isFalse);
      expect(containsInlineMarkup('# Shopping'), isFalse);
      expect(containsInlineMarkup('1. milk'), isFalse);

      expect(containsInlineMarkup('```\ncode\n```'), isFalse);

      expect(containsMarkup('- milk'), isTrue);
      expect(containsMarkup('- *milk*'), isTrue);
    });

    test('a plain line is inline-plain and block-plain alike', () {
      const source = 'Buy a descaler for the espresso machine.';

      expect(containsInlineMarkup(source), isFalse);
      expect(containsMarkup(source), isFalse);

      expect(parse(source).single, MarkdownParagraph([const Span(source)]));
    });
  });

  group('a positioned image', () {
    test('is a block carrying the attachment id and the alt text', () {
      final blocks = parse('![Route map](synapse-attachment:a1b2c3)');

      expect(blocks, hasLength(1));
      expect(blocks.single, isA<MarkdownImage>());
      final image = blocks.single as MarkdownImage;
      expect(image.attachmentId, 'a1b2c3');
      expect(image.alt, 'Route map');
    });

    test('an empty alt is still a marker', () {
      final image =
          parse('![](synapse-attachment:a1b2c3)').single as MarkdownImage;

      expect(image.attachmentId, 'a1b2c3');
      expect(image.alt, '');
    });

    test('is its own block between two paragraphs', () {
      final blocks = parse(
        'Before the picture.\n\n'
        '![Route map](synapse-attachment:a1b2c3)\n\n'
        'After the picture.',
      );

      expect(blocks, hasLength(3));
      expect(blocks.first, isA<MarkdownParagraph>());
      expect(blocks[1], isA<MarkdownImage>());
      expect(blocks.last, isA<MarkdownParagraph>());
    });

    test('an image that is not an attachment is not a marker', () {
      final blocks = parse('![x](https://example.com/a.png)');

      expect(blocks.single, isA<MarkdownParagraph>());
    });

    test('a marker in the middle of a sentence is not a block', () {
      final blocks = parse('See ![x](synapse-attachment:a1) here.');

      expect(blocks.single, isA<MarkdownParagraph>());
    });

    test('containsMarkup answers true, so the read view renders it', () {
      expect(
        containsMarkup('![x](synapse-attachment:a1b2c3)'),
        isTrue,
        reason: 'a marker that is not rendered is a marker nobody can see',
      );
    });
  });
}
