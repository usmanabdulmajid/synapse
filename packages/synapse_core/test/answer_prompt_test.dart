library;

import 'package:synapse_core/synapse_core.dart';
import 'package:test/test.dart';

const _candidates = [
  ContextCandidate(
    chunkId: 'note-a#0',
    noteId: 'note-a',
    text: 'The spare key is under the third flowerpot.',
  ),
  ContextCandidate(
    chunkId: 'note-b#0',
    noteId: 'note-b',
    text: 'The alarm code is the year we moved in, 2019.',
  ),
];

void main() {
  group('AnswerPromptBuilder', () {
    test('numbers passages from 1 and includes their text', () {
      const builder = AnswerPromptBuilder();

      final prompt = builder.build(
        question: 'Where is the key?',
        passages: _candidates,
      );

      expect(
        prompt,
        contains('[1] The spare key is under the third flowerpot.'),
      );
      expect(
        prompt,
        contains('[2] The alarm code is the year we moved in, 2019.'),
      );
      expect(prompt, contains('Question: Where is the key?'));
    });

    test('states the context-only rule and the refusal sentinel', () {
      const builder = AnswerPromptBuilder();
      final prompt = builder.build(question: 'q', passages: _candidates);

      expect(prompt, contains('ONLY the numbered passages'));
      expect(prompt, contains(notInNotesSentinel));
    });

    test('says so explicitly when there are no passages', () {
      const builder = AnswerPromptBuilder();

      final prompt = builder.build(question: 'Anything?', passages: const []);

      expect(prompt, contains('Passages:\n(none)'));
      expect(prompt, isNot(contains('[1] ')));
      expect(prompt, contains('Question: Anything?'));
    });

    test('drops a passage that does not fit the token budget', () {
      const builder = AnswerPromptBuilder(
        contextBuilder: ContextBuilder(tokenBudget: 10),
      );
      final longText = 'x' * 400;

      final prompt = builder.build(
        question: 'q',
        passages: [
          ContextCandidate(chunkId: 'big#0', noteId: 'big', text: longText),
          const ContextCandidate(
            chunkId: 'small#0',
            noteId: 'small',
            text: 'tiny',
          ),
        ],
      );

      expect(prompt, contains('[1] tiny'));
      expect(prompt, isNot(contains(longText)));
    });

    test('marker numbers in the prompt match the context mapping', () {
      const builder = AnswerPromptBuilder();
      const contextBuilder = ContextBuilder();

      final prompt = builder.build(question: 'q', passages: _candidates);
      final context = contextBuilder.build(_candidates);

      for (final passage in context.passages) {
        expect(prompt, contains('[${passage.marker}]'));
      }
      expect(context.chunkIdForMarker(1), 'note-a#0');
    });
  });

  group('validateAnswer', () {
    const contextBuilder = ContextBuilder();

    BuiltContext contextOf(List<ContextCandidate> candidates) =>
        contextBuilder.build(candidates);

    test('accepts an answer that cites a passage it was given', () {
      final context = contextOf(_candidates);
      final result = validateAnswer(
        answer: 'The spare key is under the flowerpot [1].',
        builtContext: context,
      );

      expect(result.citations, [1]);
      expect(result.rejectedMarkers, isEmpty);
      expect(result.isGrounded, isTrue);
      expect(result.isAcceptable, isTrue);
    });

    test('rejects a marker that was never offered', () {
      final context = contextOf(_candidates);

      final result = validateAnswer(
        answer: 'Something I made up [7].',
        builtContext: context,
      );

      expect(result.rejectedMarkers, hasLength(1));
      expect(result.rejectedMarkers.first.marker, 7);
      expect(result.isGrounded, isFalse);

      expect(result.isAcceptable, isFalse);
    });

    test('rejects a partially hallucinated citation set', () {
      final context = contextOf(_candidates);

      final result = validateAnswer(
        answer: 'The key is under the flowerpot [1], and the code is 2019 [9].',
        builtContext: context,
      );

      expect(result.citations, [1]);
      expect(result.rejectedMarkers, hasLength(1));
      expect(result.rejectedMarkers.first.marker, 9);
      expect(result.isAcceptable, isFalse);
    });

    test('an uncited answer is unverifiable, not acceptable', () {
      final context = contextOf(_candidates);

      final result = validateAnswer(
        answer: 'The key is under the flowerpot.',
        builtContext: context,
      );

      expect(result.citations, isEmpty);
      expect(result.rejectedMarkers, isEmpty);
      expect(result.isGrounded, isTrue);

      expect(result.hasCitations, isFalse);
      expect(result.isAcceptable, isFalse);
    });

    test('honours the NOT_IN_NOTES refusal without citations', () {
      final context = contextOf(_candidates);

      final result = validateAnswer(
        answer: notInNotesSentinel,
        builtContext: context,
      );

      expect(result.saysNotInNotes, isTrue);

      expect(result.isAcceptable, isTrue);
    });

    test(
      'does not treat the refusal sentinel inside an answer as a refusal',
      () {
        final context = contextOf(_candidates);

        final result = validateAnswer(
          answer: 'Something I made up [9]. NOT_IN_NOTES',
          builtContext: context,
        );

        expect(result.saysNotInNotes, isFalse);
        expect(result.rejectedMarkers, isNotEmpty);
        expect(result.isAcceptable, isFalse);
      },
    );

    test('does not accept a refusal that also makes a citation claim', () {
      final context = contextOf(_candidates);

      final result = validateAnswer(
        answer: 'The key is under the flowerpot [1]. NOT_IN_NOTES',
        builtContext: context,
      );

      expect(result.saysNotInNotes, isFalse);
      expect(result.isAcceptable, isFalse);
    });

    test('detects the refusal even with surrounding whitespace or case', () {
      final context = contextOf(_candidates);

      final result = validateAnswer(
        answer: '  not_in_notes  ',
        builtContext: context,
      );

      expect(result.saysNotInNotes, isTrue);
    });

    test('accepts the multi-marker form the prompt asks for', () {
      final context = contextOf(_candidates);

      final result = validateAnswer(
        answer: 'The key is under the flowerpot and the code is 2019 [1, 2].',
        builtContext: context,
      );

      expect(result.citations, [1, 2]);
      expect(result.isAcceptable, isTrue);
    });

    test(
      'accepts the whitespace-separated form its bracket grammar permits',
      () {
        final context = contextOf(_candidates);

        final result = validateAnswer(
          answer: 'The key is under the flowerpot and the code is 2019 [1 2].',
          builtContext: context,
        );

        expect(result.citations, [1, 2]);
        expect(result.rejectedMarkers, isEmpty);
        expect(result.isAcceptable, isTrue);
      },
    );

    test('a marker pointing past the end of the context is rejected', () {
      final context = contextOf(_candidates);

      final result = validateAnswer(
        answer: 'Something [3].',
        builtContext: context,
      );

      expect(result.rejectedMarkers.single.marker, 3);
      expect(result.isAcceptable, isFalse);
    });

    test('an empty answer is neither grounded nor acceptable', () {
      final context = contextOf(_candidates);

      final result = validateAnswer(answer: '', builtContext: context);

      expect(result.hasText, isFalse);
      expect(result.isAcceptable, isFalse);
    });
  });

  group('crossCheckCitations', () {
    test('every cited chunk was retrieved', () {
      const contextBuilder = ContextBuilder();
      final context = contextBuilder.build(_candidates);

      final validation = crossCheckCitations(
        markers: [1, 2],
        builtContext: context,
      );

      expect(validation.unknown, isEmpty);
      expect(validation.valid, {'note-a#0', 'note-b#0'});
      expect(validation.uncited, isEmpty);
    });

    test('reports passages the answer ignored as uncited', () {
      const contextBuilder = ContextBuilder();
      final context = contextBuilder.build(_candidates);

      final validation = crossCheckCitations(
        markers: [1],
        builtContext: context,
      );

      expect(validation.valid, {'note-a#0'});
      expect(validation.uncited, {'note-b#0'});
    });
  });

  group('prompt contract', () {
    test(
      'a model reply that cites a real passage survives the full round trip',
      () {
        const builder = AnswerPromptBuilder();
        const contextBuilder = ContextBuilder();

        final context = contextBuilder.build(_candidates);
        builder.build(question: 'Where is the key?', passages: _candidates);

        final reply = 'The key is under the third flowerpot [1].';
        final validated = validateAnswer(answer: reply, builtContext: context);
        final crossChecked = crossCheckCitations(
          markers: validated.citations,
          builtContext: context,
        );

        expect(validated.isAcceptable, isTrue);
        expect(crossChecked.isGrounded, isTrue);
        expect(context.chunkIdForMarker(validated.citations.first), 'note-a#0');
      },
    );
  });
}
