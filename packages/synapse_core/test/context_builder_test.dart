import 'package:synapse_core/synapse_core.dart';
import 'package:test/test.dart';

ContextCandidate _candidate(String id, int length, {String noteId = 'n1'}) =>
    ContextCandidate(chunkId: id, noteId: noteId, text: 'x' * length);

void main() {
  group('ContextBuilder', () {
    const builder = ContextBuilder();

    test('returns an empty context for no candidates', () {
      final context = builder.build(const <ContextCandidate>[]);

      expect(context.isEmpty, isTrue);
      expect(context.text, isEmpty);
      expect(context.tokenEstimate, 0);
      expect(context.chunkIds, isEmpty);
    });

    test('numbers passages from one, in rank order', () {
      final context = builder.build(<ContextCandidate>[
        _candidate('c1', 40),
        _candidate('c2', 40),
        _candidate('c3', 40),
      ]);

      expect(context.passages.map((p) => p.marker), [1, 2, 3]);
      expect(context.chunkIds, ['c1', 'c2', 'c3']);
    });

    test('carries the note id through so the UI can open the source note', () {
      final context = builder.build(<ContextCandidate>[
        _candidate('c1', 40, noteId: 'note-coffee'),
        _candidate('c2', 40, noteId: 'note-tax'),
      ]);

      expect(context.passages.map((p) => p.noteId), [
        'note-coffee',
        'note-tax',
      ]);
    });

    test('renders markers into the context text', () {
      final context = builder.build(<ContextCandidate>[
        _candidate('c1', 4),
        _candidate('c2', 4),
      ]);

      expect(context.text, '[1] xxxx\n\n[2] xxxx');
    });

    test('keeps passage text verbatim, never truncated', () {
      final text = 'A passage that must survive intact. ' * 3;
      final context = builder.build(<ContextCandidate>[
        ContextCandidate(chunkId: 'c1', noteId: 'n1', text: text),
      ]);

      expect(context.passages.single.text, text);
    });

    test('estimates tokens from text length', () {
      expect(builder.estimateTokens('x' * 40), 10);
      expect(builder.estimateTokens(''), 0);
      expect(builder.estimateTokens('x'), 1);
    });

    test('sums the token estimate of included passages only', () {
      final context = builder.build(<ContextCandidate>[
        _candidate('c1', 40),
        _candidate('c2', 40),
      ]);

      expect(context.passages.map((p) => p.tokenEstimate), [10, 10]);
      expect(context.tokenEstimate, 20);
    });

    test('drops a passage that would exceed the budget and records it', () {
      const tight = ContextBuilder(tokenBudget: 30);
      final context = tight.build(<ContextCandidate>[
        _candidate('c1', 40),
        _candidate('c2', 100),
      ]);

      expect(context.chunkIds, ['c1']);
      expect(context.droppedChunkIds, ['c2']);
      expect(context.tokenEstimate, 10);
    });

    test('keeps scanning after a drop so a later short passage still fits', () {
      const tight = ContextBuilder(tokenBudget: 40);
      final context = tight.build(<ContextCandidate>[
        _candidate('long-1', 100),
        _candidate('too-long', 100),
        _candidate('short', 40),
      ]);

      expect(context.chunkIds, ['long-1', 'short']);
      expect(context.droppedChunkIds, ['too-long']);
      expect(context.passages.map((p) => p.marker), [1, 2]);
    });

    test('drops everything when the budget cannot fit one passage', () {
      const tiny = ContextBuilder(tokenBudget: 1);
      final context = tiny.build(<ContextCandidate>[
        _candidate('c1', 40),
        _candidate('c2', 40),
      ]);

      expect(context.isEmpty, isTrue);
      expect(context.droppedChunkIds, ['c1', 'c2']);
    });

    test('honours a custom characters-per-token ratio', () {
      const wide = ContextBuilder(tokenBudget: 100, charsPerToken: 1);
      final context = wide.build(<ContextCandidate>[_candidate('c1', 40)]);

      expect(context.passages.single.tokenEstimate, 40);
    });

    test('rejects an impossible configuration', () {
      expect(
        () => ContextBuilder(tokenBudget: 0),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => ContextBuilder(charsPerToken: 0),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('BuiltContext citation mapping', () {
    const builder = ContextBuilder();
    late BuiltContext context;

    setUp(() {
      context = builder.build(<ContextCandidate>[
        _candidate('c1', 40),
        _candidate('c2', 40),
      ]);
    });

    test('resolves a known marker to its chunk id', () {
      expect(context.chunkIdForMarker(1), 'c1');
      expect(context.chunkIdForMarker(2), 'c2');
    });

    test('returns null for a marker with no passage', () {
      expect(context.chunkIdForMarker(3), isNull);
      expect(context.chunkIdForMarker(0), isNull);
    });

    test('resolves model markers into chunk ids', () {
      expect(context.citedChunkIds([1, 2]), <String>{'c1', 'c2'});
    });

    test(
      'marks an out-of-range marker as unresolvable, not as a silent drop',
      () {
        final cited = context.citedChunkIds([1, 9]);

        expect(cited, contains('unresolved-marker-9'));
        expect(cited, contains('c1'));
      },
    );

    test('an unresolvable marker fails citation validation', () {
      final cited = context.citedChunkIds([9]);
      final validation = validateCitations(
        cited: cited,
        retrieved: context.chunkIds,
      );

      expect(validation.isGrounded, isFalse);
      expect(validation.unknown, <String>{'unresolved-marker-9'});
    });

    test('a fully resolved citation set validates against its own context', () {
      final cited = context.citedChunkIds([1]);
      final validation = validateCitations(
        cited: cited,
        retrieved: context.chunkIds,
      );

      expect(validation.isAcceptable, isTrue);
    });
  });
}
