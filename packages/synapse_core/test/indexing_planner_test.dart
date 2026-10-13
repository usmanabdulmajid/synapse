import 'package:synapse_core/synapse_core.dart';
import 'package:test/test.dart';

StoredChunk _stored(
  String id,
  String text, {
  EmbeddingStatus status = EmbeddingStatus.embedded,
}) =>
    StoredChunk(chunkId: id, contentHash: contentHashOf(text), status: status);

DesiredChunk _desired(String id, String text) =>
    DesiredChunk.of(chunkId: id, text: text);

String _noteWith(int sentences) => List<String>.generate(
  sentences,
  (i) => 'Sentence $i records a distinct detail about the subject at hand.',
).join(' ');

void main() {
  const planner = IndexingPlanner();

  group('contentHashOf', () {
    test('matches the published SHA-256 vector for "abc"', () {
      expect(
        contentHashOf('abc'),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
    });

    test('matches the published SHA-256 vector for empty input', () {
      expect(
        contentHashOf(''),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
    });

    test('is deterministic for the same text', () {
      expect(contentHashOf('same text'), contentHashOf('same text'));
    });

    test('differs for different text', () {
      expect(contentHashOf('a'), isNot(contentHashOf('b')));
    });
  });

  group('DesiredChunk.of', () {
    test('derives the hash from the text so callers cannot forget', () {
      final chunk = DesiredChunk.of(chunkId: 'c1', text: 'hello');

      expect(chunk.chunkId, 'c1');
      expect(chunk.text, 'hello');
      expect(chunk.contentHash, contentHashOf('hello'));
    });
  });

  group('IndexingPlanner', () {
    test('embeds everything when nothing is stored yet', () {
      final plan = planner.plan(
        stored: const [],
        desired: [_desired('a', 'one'), _desired('b', 'two')],
      );

      expect(plan.toEmbed.map((c) => c.chunkId), ['a', 'b']);
      expect(plan.toReuse, isEmpty);
      expect(plan.toDelete, isEmpty);
      expect(plan.isNoop, isFalse);
      expect(plan.embedCount, 2);
    });

    test('reuses an unchanged chunk that is already embedded', () {
      final plan = planner.plan(
        stored: [_stored('a', 'one')],
        desired: [_desired('a', 'one')],
      );

      expect(plan.toReuse, ['a']);
      expect(plan.toEmbed, isEmpty);
      expect(plan.isNoop, isTrue);
    });

    test('re-embeds when the text changed under the same id', () {
      final plan = planner.plan(
        stored: [_stored('a', 'before')],
        desired: [_desired('a', 'after')],
      );

      expect(plan.toEmbed.map((c) => c.chunkId), ['a']);
      expect(plan.toReuse, isEmpty);
    });

    test('re-embeds a pending chunk even when the hash already matches', () {
      final plan = planner.plan(
        stored: [_stored('a', 'one', status: EmbeddingStatus.pending)],
        desired: [_desired('a', 'one')],
      );

      expect(plan.toEmbed.map((c) => c.chunkId), ['a']);
      expect(plan.toReuse, isEmpty);
    });

    test('re-embeds a failed chunk so a retry is possible', () {
      final plan = planner.plan(
        stored: [_stored('a', 'one', status: EmbeddingStatus.failed)],
        desired: [_desired('a', 'one')],
      );

      expect(plan.toEmbed.map((c) => c.chunkId), ['a']);
    });

    test('deletes stored chunks that the text no longer contains', () {
      final plan = planner.plan(
        stored: [_stored('a', 'one'), _stored('b', 'two')],
        desired: [_desired('a', 'one')],
      );

      expect(plan.toReuse, ['a']);
      expect(plan.toDelete, ['b']);
      expect(plan.isNoop, isFalse);
    });

    test('handles new, edited, retried and removed chunks in one pass', () {
      final plan = planner.plan(
        stored: [
          _stored('keep', 'unchanged'),
          _stored('edit', 'old text'),
          _stored('pending', 'p', status: EmbeddingStatus.pending),
          _stored('failed', 'f', status: EmbeddingStatus.failed),
          _stored('gone', 'g'),
        ],
        desired: [
          _desired('keep', 'unchanged'),
          _desired('edit', 'new text'),
          _desired('pending', 'p'),
          _desired('failed', 'f'),
          _desired('added', 'a'),
        ],
      );

      expect(plan.toReuse, ['keep']);
      expect(plan.toEmbed.map((c) => c.chunkId), [
        'edit',
        'pending',
        'failed',
        'added',
      ]);
      expect(plan.toDelete, ['gone']);
    });

    test('is a no-op when the store already matches the text', () {
      final plan = planner.plan(
        stored: [_stored('a', 'one'), _stored('b', 'two')],
        desired: [_desired('a', 'one'), _desired('b', 'two')],
      );

      expect(plan.isNoop, isTrue);
      expect(plan.toDelete, isEmpty);
      expect(plan.embedCount, 0);
    });

    test('preserves desired order among chunks to embed', () {
      final plan = planner.plan(
        stored: const [],
        desired: [
          _desired('c', 'three'),
          _desired('a', 'one'),
          _desired('b', 'two'),
        ],
      );

      expect(plan.toEmbed.map((c) => c.chunkId), ['c', 'a', 'b']);
    });

    test('preserves stored order among chunks to delete', () {
      final plan = planner.plan(
        stored: [_stored('z', 'z'), _stored('y', 'y'), _stored('x', 'x')],
        desired: const [],
      );

      expect(plan.toDelete, ['z', 'y', 'x']);
    });

    test('rejects a store that repeats a chunk id', () {
      expect(
        () => planner.plan(
          stored: [_stored('a', 'one'), _stored('a', 'two')],
          desired: const [],
        ),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message.toString(),
            'message',
            contains('Duplicate stored chunk id'),
          ),
        ),
      );
    });

    test('rejects a desired list that repeats a chunk id', () {
      expect(
        () => planner.plan(
          stored: const [],
          desired: [_desired('a', 'one'), _desired('a', 'one')],
        ),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message.toString(),
            'message',
            contains('Duplicate desired chunk id'),
          ),
        ),
      );
    });
  });

  group('incremental indexing across a real edit', () {
    const chunker = TextChunker();
    const noteId = 'note-1';

    List<DesiredChunk> desiredFor(String text) => <DesiredChunk>[
      for (final chunk in chunker.chunk(text))
        DesiredChunk.of(chunkId: '$noteId#${chunk.index}', text: chunk.text),
    ];

    test('an append re-embeds only the tail, not the whole note', () {
      final original = _noteWith(90);

      final initial = planner.plan(
        stored: const [],
        desired: desiredFor(original),
      );
      expect(initial.toEmbed.length, greaterThanOrEqualTo(4));
      expect(initial.toReuse, isEmpty);

      final stored = <StoredChunk>[
        for (final chunk in initial.toEmbed)
          StoredChunk(
            chunkId: chunk.chunkId,
            contentHash: chunk.contentHash,
            status: EmbeddingStatus.embedded,
          ),
      ];

      final repeat = planner.plan(
        stored: stored,
        desired: desiredFor(original),
      );
      expect(repeat.isNoop, isTrue);
      expect(repeat.toReuse, hasLength(stored.length));

      final appended =
          '$original An extra closing remark changes only the very tail.';
      final afterEdit = planner.plan(
        stored: stored,
        desired: desiredFor(appended),
      );

      expect(afterEdit.toEmbed, isNotEmpty);
      expect(afterEdit.toReuse, isNotEmpty);
      expect(afterEdit.toDelete, isEmpty);
      expect(
        afterEdit.toEmbed.length,
        lessThan(stored.length),
        reason: 'an append must not invalidate the whole note',
      );
    });

    test('clearing a note deletes every stored chunk', () {
      final note = _noteWith(30);
      final initial = planner.plan(stored: const [], desired: desiredFor(note));
      final stored = <StoredChunk>[
        for (final chunk in initial.toEmbed)
          StoredChunk(
            chunkId: chunk.chunkId,
            contentHash: chunk.contentHash,
            status: EmbeddingStatus.embedded,
          ),
      ];

      final cleared = planner.plan(stored: stored, desired: const []);

      expect(cleared.toDelete, hasLength(stored.length));
      expect(cleared.toEmbed, isEmpty);
    });
  });
}
