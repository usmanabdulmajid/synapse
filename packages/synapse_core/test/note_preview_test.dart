library;

import 'package:synapse_core/synapse_core.dart';
import 'package:test/test.dart';

typedef Span = InlineMarkdownSpan;

void main() {
  group('NotePreview', () {
    test('a plain paragraph is one text block of the typed words', () {
      final preview = NotePreview.of('Milk and eggs.');

      expect(preview.blocks, hasLength(1));
      final block = preview.blocks.single;
      expect(block, isA<PreviewText>());
      final text = block as PreviewText;
      expect(text.spans, <Span>[const Span('Milk and eggs.')]);
      expect(text.heading, isFalse);
      expect(text.headingLevel, 0);
      expect(preview.omitted, isFalse);
    });

    test('emphasis and code arrive as spans, with no markers left', () {
      final preview = NotePreview.of(
        'Mix **two** eggs with *milk* and `salt`.',
      );

      final text = preview.blocks.single as PreviewText;
      expect(text.spans, <Span>[
        const Span('Mix '),
        const Span('two', strong: true),
        const Span(' eggs with '),
        const Span('milk', emphasis: true),
        const Span(' and '),
        const Span('salt', code: true),
        const Span('.'),
      ]);
      for (final span in text.spans) {
        expect(span.text, isNot(contains('*')), reason: span.text);
        expect(span.text, isNot(contains('`')), reason: span.text);
      }
    });

    test('a bulleted run keeps four and records the omission', () {
      final preview = NotePreview.of(
        '- one\n- two\n- three\n- four\n- five\n- six\n- seven',
      );

      expect(preview.blocks, hasLength(4));
      expect(
        [for (final block in preview.blocks) (block as PreviewList).spans],
        <List<Span>>[
          <Span>[const Span('one')],
          <Span>[const Span('two')],
          <Span>[const Span('three')],
          <Span>[const Span('four')],
        ],
      );
      expect(
        [for (final block in preview.blocks) (block as PreviewList).ordered],
        <bool>[false, false, false, false],
      );
      expect(
        [
          for (final block in preview.blocks)
            (block as PreviewList).omittedAfter,
        ],
        <bool>[false, false, false, true],
      );
      expect(preview.omitted, isTrue);
    });

    test('a run of exactly four keeps four and records no omission', () {
      final preview = NotePreview.of('- one\n- two\n- three\n- four');

      expect(preview.blocks, hasLength(4));
      expect(
        [
          for (final block in preview.blocks)
            (block as PreviewList).omittedAfter,
        ],
        <bool>[false, false, false, false],
      );
      expect(preview.omitted, isFalse);
    });

    test('two runs keep four each, and the omission belongs to its run', () {
      final preview = NotePreview.of(
        '- one\n- two\n- three\n- four\n- five\n\n'
        'between\n\n'
        '- six\n- seven\n- eight\n- nine\n- ten',
      );

      expect(preview.blocks, hasLength(9));
      expect(preview.blocks[4], isA<PreviewText>());
      expect((preview.blocks[4] as PreviewText).spans, <Span>[
        const Span('between'),
      ]);
      final firstRun = preview.blocks.take(4).cast<PreviewList>().toList();
      final secondRun = preview.blocks.skip(5).cast<PreviewList>().toList();
      expect(
        [for (final item in firstRun) item.spans.single.text],
        <String>['one', 'two', 'three', 'four'],
      );
      expect(
        [for (final item in firstRun) item.omittedAfter],
        <bool>[false, false, false, true],
      );
      expect(
        [for (final item in secondRun) item.spans.single.text],
        <String>['six', 'seven', 'eight', 'nine'],
      );
      expect(
        [for (final item in secondRun) item.omittedAfter],
        <bool>[false, false, false, true],
      );
      expect(preview.omitted, isTrue);
    });

    test('a numbered run keeps the author\'s ordinals: 1..4 and 3..6', () {
      final fromOne = NotePreview.of(
        '1. one\n2. two\n3. three\n4. four\n5. five',
      );
      expect(
        [for (final block in fromOne.blocks) (block as PreviewList).ordinal],
        <int?>[1, 2, 3, 4],
      );
      expect(
        [for (final block in fromOne.blocks) (block as PreviewList).ordered],
        <bool>[true, true, true, true],
      );
      expect((fromOne.blocks.last as PreviewList).omittedAfter, isTrue);

      final fromThree = NotePreview.of('3. three\n4. four\n5. five\n6. six');
      expect(
        [for (final block in fromThree.blocks) (block as PreviewList).ordinal],
        <int?>[3, 4, 5, 6],
      );
      expect(fromThree.omitted, isFalse);
    });

    test('maxListItems caps each run', () {
      final preview = NotePreview.of('- one\n- two\n- three', maxListItems: 2);

      expect(preview.blocks, hasLength(2));
      expect((preview.blocks.last as PreviewList).omittedAfter, isTrue);
      expect(preview.omitted, isTrue);
    });

    test('a checklist keeps four items and every stored checked state', () {
      final preview = NotePreview.of(
        '- [x] milk\n- [ ] eggs\n- [x] bread\n- [ ] tea\n'
        '- [x] jam\n- [ ] rice',
      );

      expect(preview.blocks, hasLength(4));
      final items = preview.blocks.cast<PreviewChecklist>().toList();
      expect(
        [for (final item in items) item.spans.single.text],
        <String>['milk', 'eggs', 'bread', 'tea'],
      );
      expect(
        [for (final item in items) item.checked],
        <bool>[true, false, true, false],
      );
      expect(
        [for (final item in items) item.omittedAfter],
        <bool>[false, false, false, true],
      );
      expect(preview.omitted, isTrue);
    });

    test('a checklist of exactly four records no omission', () {
      final preview = NotePreview.of(
        '- [x] milk\n- [ ] eggs\n- [x] bread\n- [ ] tea',
      );

      expect(preview.blocks, hasLength(4));
      expect(
        [
          for (final item in preview.blocks.cast<PreviewChecklist>())
            item.omittedAfter,
        ],
        <bool>[false, false, false, false],
      );
      expect(preview.omitted, isFalse);
    });

    test('a change of list kind starts a new run', () {
      final preview = NotePreview.of(
        '- a\n- b\n- c\n- d\n- e\n'
        '1. one\n2. two\n3. three\n4. four\n5. five',
      );

      expect(preview.blocks, hasLength(8));
      final bullets = preview.blocks
          .cast<PreviewList>()
          .where((item) => !item.ordered)
          .toList();
      final numbers = preview.blocks
          .cast<PreviewList>()
          .where((item) => item.ordered)
          .toList();
      expect(bullets, hasLength(4));
      expect(numbers, hasLength(4));
      expect([for (final item in numbers) item.ordinal], <int?>[1, 2, 3, 4]);
      expect(bullets.last.omittedAfter, isTrue);
      expect(numbers.last.omittedAfter, isTrue);
      expect(preview.omitted, isTrue);
    });

    test('a mixed note keeps every block in its own order', () {
      final preview = NotePreview.of(
        'Intro\n\n- a\n- b\n- c\n- d\n- e\n\nOutro',
      );

      expect(preview.blocks, hasLength(6));
      expect(preview.blocks.first, isA<PreviewText>());
      expect((preview.blocks.first as PreviewText).spans, <Span>[
        const Span('Intro'),
      ]);
      final items = preview.blocks.skip(1).take(4).cast<PreviewList>().toList();
      expect(
        [for (final item in items) item.spans.single.text],
        <String>['a', 'b', 'c', 'd'],
      );
      expect(items.last.omittedAfter, isTrue);
      expect(preview.blocks.last, isA<PreviewText>());
      expect((preview.blocks.last as PreviewText).spans, <Span>[
        const Span('Outro'),
      ]);
      expect(preview.omitted, isTrue);
    });

    test('a heading keeps its level and is not a plain paragraph', () {
      final preview = NotePreview.of('# Shopping\n\n## Milk');

      expect(preview.blocks, hasLength(2));
      final first = preview.blocks.first as PreviewText;
      expect(first.heading, isTrue);
      expect(first.headingLevel, 1);
      expect(first.spans, <Span>[const Span('Shopping')]);
      final second = preview.blocks.last as PreviewText;
      expect(second.heading, isTrue);
      expect(second.headingLevel, 2);
      expect(second.spans, <Span>[const Span('Milk')]);
    });

    test('a code block arrives as literal code spans, not fence markers', () {
      final preview = NotePreview.of(
        'before\n\n```\nfinal x = 1;\n```\n\nafter',
      );

      expect(preview.blocks, hasLength(3));
      final code = preview.blocks[1] as PreviewText;
      expect(code.heading, isFalse);
      expect(code.headingLevel, 0);
      expect(code.spans, <Span>[const Span('final x = 1;', code: true)]);
      expect((preview.blocks.first as PreviewText).spans, <Span>[
        const Span('before'),
      ]);
      expect((preview.blocks.last as PreviewText).spans, <Span>[
        const Span('after'),
      ]);
    });

    test('an image marker alone is one image block, with its alt and id', () {
      final preview = NotePreview.of('![a cat](synapse-attachment:att-1)');

      expect(preview.blocks, hasLength(1));
      final image = preview.blocks.single as PreviewImage;
      expect(image.alt, 'a cat');
      expect(image.attachmentId, 'att-1');
      expect(preview.omitted, isFalse);
    });

    test('an image between paragraphs keeps its own position', () {
      final preview = NotePreview.of(
        'Before\n\n![a cat](synapse-attachment:att-1)\n\nAfter',
      );

      expect(preview.blocks, hasLength(3));
      expect((preview.blocks.first as PreviewText).spans, <Span>[
        const Span('Before'),
      ]);
      final image = preview.blocks[1] as PreviewImage;
      expect(image.alt, 'a cat');
      expect(image.attachmentId, 'att-1');
      expect((preview.blocks.last as PreviewText).spans, <Span>[
        const Span('After'),
      ]);
    });

    test('empty and whitespace-only bodies are the empty preview', () {
      for (final body in <String>['', '   ', '\n\n', ' \t\n  \n']) {
        final preview = NotePreview.of(body);

        expect(preview.blocks, isEmpty, reason: 'for "$body"');
        expect(preview.omitted, isFalse, reason: 'for "$body"');
      }
    });

    test('a marker-only body has no blocks and does not throw', () {
      for (final body in <String>['- [ ] ', '- [ ]', '``', '- [ ]\n- [ ]\n']) {
        final preview = NotePreview.of(body);

        expect(preview.blocks, isEmpty, reason: 'for "$body"');
        expect(preview.omitted, isFalse, reason: 'for "$body"');
      }
    });
  });
}
