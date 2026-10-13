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
}

String _longNote() => List<String>.generate(
  60,
  (i) => 'Sentence number $i explains something moderately detailed here.',
).join(' ');
