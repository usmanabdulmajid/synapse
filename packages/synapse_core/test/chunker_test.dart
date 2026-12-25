import 'package:synapse_core/synapse_core.dart';
import 'package:test/test.dart';

void main() {
  group('TextChunker', () {
    const chunker = TextChunker();

    test('returns no chunks for blank input', () {
      expect(chunker.chunk(''), isEmpty);
      expect(chunker.chunk('   \n\n  '), isEmpty);
    });

    test('keeps a short note in a single chunk', () {
      const text = 'A short note. It has two sentences.';
      final chunks = chunker.chunk(text);

      expect(chunks, hasLength(1));
      expect(chunks.single.text, text);
      expect(chunks.single.start, 0);
      expect(chunks.single.end, text.length);
      expect(chunks.single.index, 0);
    });

    test('every chunk round-trips to its exact source span', () {
      final text = _longNote();
      final chunks = chunker.chunk(text);

      expect(chunks, isNotEmpty);
      for (final chunk in chunks) {
        expect(
          text.substring(chunk.start, chunk.end),
          chunk.text,
          reason: 'chunk $chunk must map back to the source exactly',
        );
      }
    });

    test('indexes chunks sequentially from zero', () {
      final chunks = chunker.chunk(_longNote());
      expect(
        chunks.map((c) => c.index).toList(),
        List<int>.generate(chunks.length, (i) => i),
      );
    });

    test('splits a long note into several chunks', () {
      expect(chunker.chunk(_longNote()).length, greaterThan(3));
    });

    test('overlaps consecutive chunks so boundary passages survive', () {
      final chunks = chunker.chunk(_longNote());

      for (var i = 1; i < chunks.length; i++) {
        expect(
          chunks[i].start,
          lessThan(chunks[i - 1].end),
          reason: 'chunk $i should overlap chunk ${i - 1}',
        );
      }
    });

    test('fills each non-final chunk up to targetChars', () {
      final chunks = chunker.chunk(_longNote());

      for (final chunk in chunks.take(chunks.length - 1)) {
        expect(chunk.length, greaterThanOrEqualTo(chunker.config.targetChars));
      }
    });

    test('never exceeds maxChars when there are no sentence boundaries', () {
      final chunks = chunker.chunk('a' * 5000);

      expect(chunks, isNotEmpty);
      for (final chunk in chunks) {
        expect(chunk.length, lessThanOrEqualTo(chunker.config.maxChars));
      }
    });

    test('mechanical cuts do not split a UTF-16 surrogate pair', () {
      final text = '😀' * 100;
      const small = TextChunker(
        ChunkingConfig(targetChars: 50, maxChars: 81, overlapChars: 10),
      );
      final chunks = small.chunk(text);

      expect(chunks, isNotEmpty);
      for (final chunk in chunks) {
        if (chunk.start > 0) {
          expect(_splitsPair(text, chunk.start), isFalse);
        }
        if (chunk.end < text.length) {
          expect(_splitsPair(text, chunk.end), isFalse);
        }
        expect(text.substring(chunk.start, chunk.end), chunk.text);
      }
    });

    test('splits mechanically with overlap when punctuation is absent', () {
      final chunks = chunker.chunk('a' * 5000);

      expect(chunks.length, greaterThan(1));
      for (var i = 1; i < chunks.length; i++) {
        expect(chunks[i].start, lessThan(chunks[i - 1].end));
      }
    });

    test('terminates and covers the document on mixed pathological input', () {
      final text = '${'word ' * 400}\n\n${'x' * 3000}';
      final chunks = chunker.chunk(text);

      expect(chunks, isNotEmpty);
      expect(chunks.last.end, text.length);
      for (var i = 1; i < chunks.length; i++) {
        expect(chunks[i].start, greaterThan(chunks[i - 1].start));
      }
    });

    test('does not emit empty chunks', () {
      final chunks = chunker.chunk('One. \n\n Two. \n\n\n Three.');
      for (final chunk in chunks) {
        expect(chunk.text.trim(), isNotEmpty);
      }
    });

    test('honours a custom configuration', () {
      const small = TextChunker(
        ChunkingConfig(targetChars: 60, maxChars: 80, overlapChars: 10),
      );
      final chunks = small.chunk(_longNote());

      expect(chunks.length, greaterThan(3));
      for (final chunk in chunks) {
        expect(chunk.length, lessThanOrEqualTo(80));
      }
    });

    test('rejects a configuration that cannot make progress', () {
      expect(
        () => ChunkingConfig(targetChars: 100, maxChars: 90),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => ChunkingConfig(targetChars: 100, overlapChars: 100),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('attachment markers', () {
    const chunker = TextChunker();

    const body =
        'Before the picture. It has two sentences.\n\n'
        '![Route map](synapse-attachment:3f2a-9c7e)\n\n'
        'After the picture. It has two sentences.\n';

    test('the id is never indexed, and the prose around it still is', () {
      final chunk = chunker.chunk(body).single;

      expect(
        chunk.text,
        'Before the picture. It has two sentences.'
        '\n\n\n\n'
        'After the picture. It has two sentences.',
        reason:
            'the marker is removed and the whitespace that surrounded it '
            'is not re-flowed',
      );
      expect(chunk.text, isNot(contains('3f2a-9c7e')));
      expect(chunk.text, isNot(contains('synapse-attachment')));
      expect(chunk.text, isNot(contains('![')));
    });

    test('the span still addresses the stored body, marker and all', () {
      final chunk = chunker.chunk(body).single;

      expect(chunk.start, 0);
      expect(chunk.end, body.length - 1);
      expect(
        body.substring(chunk.start, chunk.end),
        contains('![Route map](synapse-attachment:3f2a-9c7e)'),
      );

      expect(body.substring(chunk.start, chunk.end), isNot(chunk.text));
    });

    test('a body that is only a marker indexes nothing', () {
      expect(chunker.chunk('![x](synapse-attachment:abc)\n'), isEmpty);
    });

    test('a marker inside a sentence is removed too', () {
      final chunk = chunker
          .chunk('See ![x](synapse-attachment:abc) here. It is a sentence.')
          .single;

      expect(chunk.text, 'See  here. It is a sentence.');
      expect(chunk.text, isNot(contains('abc')));
    });

    test('an ordinary note is untouched by the rule', () {
      const text = 'A short note. It has two sentences.';

      expect(chunker.chunk(text).single.text, text);
    });
  });

  group('checklist markers', () {
    const chunker = TextChunker();

    const body = '- [ ] milk\n- [x] eggs\n- [X] bread\n';

    test('the box never becomes searchable text', () {
      final chunk = chunker.chunk(body).single;

      expect(chunk.text, isNot(contains('[ ]')));
      expect(chunk.text, isNot(contains('[x]')));
      expect(chunk.text, isNot(contains('[X]')));

      expect(chunk.text, contains('milk'));
      expect(chunk.text, contains('eggs'));
      expect(chunk.text, contains('bread'));
    });

    test('the offsets still address the stored body, box and all', () {
      final chunk = chunker.chunk(body).single;

      expect(chunk.start, 0);
      expect(chunk.end, body.length - 1);
      expect(
        body.substring(chunk.start, chunk.end),
        contains('- [ ] milk'),
        reason: 'a citation must be able to highlight the marker it indexes',
      );
      expect(body.substring(chunk.start, chunk.end), isNot(chunk.text));
    });

    test('the bullet stays where the box was taken out', () {
      final chunk = chunker.chunk('- [ ] milk at home.\n').single;

      expect(chunk.text, '- milk at home.');

      expect(
        '- [ ] milk at home.\n'.substring(chunk.start, chunk.end),
        '- [ ] milk at home.',
      );
    });

    test('a checklist marker in prose is left alone', () {
      const prose = 'See [x] here. It is a sentence.';
      final chunk = chunker.chunk(prose).single;

      expect(chunk.text, prose);
      expect(chunk.text, equals(prose.substring(chunk.start, chunk.end)));
    });

    test('an ordinary bullet is untouched by the rule', () {
      const bullets = '- milk at home.\n- eggs at the shop.\n';
      final chunk = chunker.chunk(bullets).single;

      expect(chunk.text, bullets.trimRight());
      expect(chunk.text, equals(bullets.substring(chunk.start, chunk.end)));
    });
  });
}

bool _splitsPair(String text, int offset) {
  if (offset <= 0 || offset >= text.length) return false;
  final before = text.codeUnitAt(offset - 1);
  final at = text.codeUnitAt(offset);
  return before >= 0xD800 && before <= 0xDBFF && at >= 0xDC00 && at <= 0xDFFF;
}

String _longNote() => List<String>.generate(
  60,
  (i) => 'Sentence number $i explains something moderately detailed here.',
).join(' ');
