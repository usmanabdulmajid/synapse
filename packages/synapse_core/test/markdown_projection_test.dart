library;

import 'package:synapse_core/synapse_core.dart';
import 'package:test/test.dart';

import 'support/markdown_corpus.dart';

const List<String> declaredSubset = [
  'a heading: `# ` … `###### `',
  'a bullet list item: `- `, `* ` or `+ `',
  'a checklist item: a bullet, then `[ ] ` or `[x] `',
  'a numbered list item: `1. `',
  'a paragraph, including its hard wraps',
  'a fenced code block',
  'a positioned image on its own line: '
      '`![alt](synapse-attachment:<attachment id>)`',
];

String? identityFailure(String label, String body) {
  final projection = MarkdownProjection.of(body);
  final outcome = projection.outcomeOf(body);
  if (outcome == ProjectionOutcome.identical) return null;
  if (outcome == ProjectionOutcome.notRepresentable) {
    return '$label: not representable '
        '(${projection.unrepresentableBlocks.map((b) => b.kind).toSet()})';
  }
  return '$label: changed ${diffStrings(body, projection.rebuild())}';
}

void main() {
  group('the declared subset', () {
    test('is stated, and is the grammar plus one image marker', () {
      expect(declaredSubset, hasLength(7));
      expect(declaredSubset.last, contains('synapse-attachment:'));
    });
  });

  group('identity over the corpus', () {
    test('every real note body round-trips character for character', () {
      expect(corpusBodies, hasLength(119));

      var identical = 0;
      var changed = 0;
      var notRepresentable = 0;
      final failures = <String>[];
      for (final entry in corpusBodies) {
        switch (MarkdownProjection.of(entry.body).outcomeOf(entry.body)) {
          case ProjectionOutcome.identical:
            identical++;
          case ProjectionOutcome.changed:
            changed++;
            failures.add(identityFailure(entry.label, entry.body)!);
          case ProjectionOutcome.notRepresentable:
            notRepresentable++;
            failures.add(identityFailure(entry.label, entry.body)!);
        }
      }

      expect(
        failures,
        isEmpty,
        reason: 'a body this app already stores must come back unchanged',
      );
      expect(identical, 119, reason: 'the corpus measurement, re-asserted');
      expect(changed, 0);
      expect(notRepresentable, 0);
    });

    test('the normalising serialiser is what would have changed them', () {
      const typedWithAsterisk = '* milk\n\nsecond paragraph\n';

      expect(
        MarkdownProjection.of(typedWithAsterisk).rebuildNormalising(),
        '- milk\n\nsecond paragraph\n',
        reason:
            'the model has one spelling for a bullet, and the note has '
            'another',
      );
    });
  });

  group('a positioned image', () {
    test('is inside the subset and comes back byte for byte', () {
      const body =
          'Before the picture.\n\n'
          '![Route map](synapse-attachment:3f2a-9c)\n\n'
          'After the picture.\n';
      final projection = MarkdownProjection.of(body);

      expect(
        projection.outcomeOf(body),
        ProjectionOutcome.identical,
        reason: 'the marker is how a note says where its image sits',
      );
      expect(projection.kinds, ['paragraph', 'image', 'paragraph']);
      expect(projection.rebuild(), body);
    });
  });

  group('a checklist item', () {
    const bodies = <String>[
      '- [ ] milk\n- [x] eggs\n- [X] bread\n',
      '* [ ] a star bullet\n',
      '+ [x] a plus bullet\n',
      '- [ ] milk\n\nsecond paragraph\n',

      '- [y] not a box\n- [ ]no space\n[ ] no bullet\n',
    ];

    for (final body in bodies) {
      test(
        'round-trips character for character: ${body.split('\n').first}',
        () {
          final projection = MarkdownProjection.of(body);

          expect(projection.outcomeOf(body), ProjectionOutcome.identical);
          expect(projection.rebuild(), body);
        },
      );
    }

    test('the normaliser has one bullet and one spelling per state', () {
      const typed = '* [X] bread\n+ [ ] milk\n';

      expect(MarkdownProjection.of(typed).rebuild(), typed);
      expect(
        MarkdownProjection.of(typed).rebuildNormalising(),
        '- [x] bread\n- [ ] milk\n',
      );
    });

    test('is its own kind, with the box subtracted from its text', () {
      final blocks = MarkdownProjection.of('- [ ] milk\n\n- [x] eggs\n').blocks;

      expect(blocks.map((block) => block.kind).toList(), [
        'checklist',
        'checklist',
      ]);
      expect(blocks.map((block) => block.text).toList(), ['milk', 'eggs']);
      expect(blocks.map((block) => block.checked).toList(), [false, true]);

      expect(blocks.first.source, startsWith('- [ ] milk\n'));
    });

    test('an edited item keeps its state, whatever the editor writes', () {
      final projection = MarkdownProjection.of('- [ ] milk\n- [x] eggs\n');

      expect(projection.rebuild(dirty: {0}), '- [ ] milk\n- [x] eggs\n');
      expect(
        MarkdownProjection.of('- [x] eggs\n').rebuild(dirty: {0}),
        '- [x] eggs\n',
      );
    });

    test('an upper-case X is normalised to the one lower-case spelling', () {
      const typed = '- [X] bread\n';

      expect(MarkdownProjection.of(typed).rebuild(), typed);
      expect(MarkdownProjection.of(typed).rebuild(dirty: {0}), '- [x] bread\n');
    });

    test('a nested checklist is refused, as a nested bullet is', () {
      const nested = '- one\n  - [ ] nested\n';
      final projection = MarkdownProjection.of(nested);

      expect(projection.outcomeOf(nested), ProjectionOutcome.notRepresentable);
      expect(projection.rebuild(), nested);
    });
  });

  group('outside the subset', () {
    const unrouted = <String, String>{
      'a table': '| a | b |\n| - | - |',
      'a block quote': '> quoted',
      'a thematic break': '---',
      'an image that is not an attachment': '![x](https://example.com/a.png)',
      'HTML': 'Press <b>the</b> button.',
      'an HTML comment': '<!-- hidden -->',
      'an inline link': 'See [the docs](https://example.com).',
      'an inline link inside a bullet': '- [the docs](https://example.com).',
      'strikethrough': '~~gone~~',
      'a thematic break that looks like a bullet': '- - -',
      'HTML inside a heading': '# Press <b>this</b>',
      'underscore bold': '__strong__',
      'a nested list': '- one\n  - nested',
      'a nested numbered list': '1. one\n   1. nested',
    };

    for (final entry in unrouted.entries) {
      test('${entry.key} is reported, and the note is untouched', () {
        final projection = MarkdownProjection.of(entry.value);

        expect(
          projection.outcomeOf(entry.value),
          ProjectionOutcome.notRepresentable,
          reason:
              '${entry.key} cannot be rewritten without changing it, so '
              'the projection must refuse it',
        );
        expect(
          projection.rebuild(),
          entry.value,
          reason: 'the caller is given the original string back, untouched',
        );
        expect(projection.representable, isFalse);
        expect(projection.unrepresentableBlocks, isNotEmpty);
      });
    }

    test('prose that only looks like markup stays representable', () {
      for (final source in [
        '5 < 3 is false, and 3 < 5 is true.',
        'The ratio is 2:1, not 1:2.',
        'A hyphen - in the middle of a sentence.',
      ]) {
        expect(
          MarkdownProjection.of(source).outcomeOf(source),
          ProjectionOutcome.identical,
          reason: '$source is prose and must not be sent to the fallback',
        );
      }
    });
  });

  group('editing one block', () {
    test('normalises that block and leaves the others byte for byte', () {
      const body = 'a soft\nwrapped line\n\nsecond paragraph\n';
      final projection = MarkdownProjection.of(body);

      expect(projection.rebuild(), body);

      expect(
        projection.rebuild(dirty: {0}),
        'a soft wrapped line\n\nsecond paragraph\n',
      );
    });
  });

  group('the block text a caller compares against', () {
    test('strips the marker each kind is spelled with', () {
      final blocks = MarkdownProjection.of(
        '# Title\n'
        '\n'
        '- a bullet\n'
        '\n'
        '- [ ] a checklist item\n'
        '\n'
        '1. a numbered item\n'
        '\n'
        'a paragraph\n'
        '\n'
        '```dart\n'
        'final x = 1;\n'
        '```\n',
      ).blocks;

      expect(blocks.map((block) => block.kind).toList(), [
        'heading',
        'bullet',
        'checklist',
        'ordered',
        'paragraph',
        'code',
      ]);
      expect(blocks.map((block) => block.text).toList(), [
        'Title',
        'a bullet',
        'a checklist item',
        'a numbered item',
        'a paragraph',
        'final x = 1;',
      ]);
    });

    test(
      'keeps a paragraph that was hard-wrapped as one block of two lines',
      () {
        final block = MarkdownProjection.of('one\ntwo\n').blocks.single;
        expect(block.kind, 'paragraph');

        expect(block.text, 'one\ntwo');
      },
    );

    test('reports an ordered item number so a rewrite keeps it', () {
      final blocks = MarkdownProjection.of(
        '1. first\n\n7. seventh\n\n- not numbered\n',
      ).blocks;
      expect(blocks[0].orderedNumber, 1);

      expect(blocks[1].orderedNumber, 7);
      expect(blocks[2].orderedNumber, isNull);
    });

    test('reports a heading level beside the words', () {
      final blocks = MarkdownProjection.of('## Two\n\n### Three\n').blocks;
      expect(blocks[0].headingLevel, 2);
      expect(blocks[1].headingLevel, 3);
      expect(
        MarkdownProjection.of('plain\n').blocks.single.headingLevel,
        isNull,
      );
    });

    test(
      'the text is the marker subtracted from the source, not a replacement',
      () {
        const body = '# Title\n\n- a bullet\n';
        for (final block in MarkdownProjection.of(body).blocks) {
          expect(block.source, isNotEmpty);
        }
        expect(MarkdownProjection.of(body).rebuild(), body);
      },
    );
  });
}
