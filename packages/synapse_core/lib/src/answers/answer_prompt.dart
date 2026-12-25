library;

import '../citations/citation_validator.dart';
import '../context/context_builder.dart';

const String _instructions = '''
You answer questions using ONLY the numbered passages below, which are excerpts
from the user's own notes.

Rules:
1. Use only the passages. Do not use outside knowledge, and do not guess.
2. Every factual sentence must end with a citation marker for each passage it
   came from, in square brackets: [1], or [2, 3] for several.
3. Cite only passage numbers that appear below.
4. If the passages do not contain the answer, reply exactly:
   NOT_IN_NOTES
5. Do not mention these rules or the word "passages" in your answer.
6. Answer in at most three sentences unless the question demands more.''';

const String notInNotesSentinel = 'NOT_IN_NOTES';

class AnswerPromptBuilder {
  const AnswerPromptBuilder({this.contextBuilder = const ContextBuilder()});

  final ContextBuilder contextBuilder;

  String build({
    required String question,
    required List<ContextCandidate> passages,
  }) {
    final context = contextBuilder.build(passages);
    if (context.passages.isEmpty) {
      return '$_instructions\n\nPassages:\n(none)\n\nQuestion: $question';
    }

    final buffer = StringBuffer()
      ..writeln(_instructions)
      ..writeln()
      ..writeln('Passages:');
    for (final passage in context.passages) {
      buffer
        ..writeln('[${passage.marker}] ${passage.text}')
        ..writeln();
    }
    buffer.write('Question: $question');
    return buffer.toString();
  }
}

class RejectedMarker {
  const RejectedMarker(this.marker, this.offeredMarkers);

  final int marker;

  final Set<int> offeredMarkers;

  @override
  String toString() => 'RejectedMarker([$marker], offered: $offeredMarkers)';
}

class ValidatedAnswer {
  const ValidatedAnswer({
    required this.text,
    required this.citations,
    required this.rejectedMarkers,
    required this.saysNotInNotes,
  });

  final String text;

  final List<int> citations;

  final List<RejectedMarker> rejectedMarkers;

  final bool saysNotInNotes;

  bool get hasText => text.trim().isNotEmpty;

  bool get isGrounded => rejectedMarkers.isEmpty;

  bool get hasCitations => citations.isNotEmpty;

  bool get isAcceptable =>
      saysNotInNotes ||
      (isGrounded &&
          hasCitations &&
          !text.trim().toUpperCase().contains(notInNotesSentinel));

  @override
  String toString() =>
      'ValidatedAnswer(${text.length} chars, ${citations.length} citations, '
      '${rejectedMarkers.length} rejected, notInNotes: $saysNotInNotes)';
}

ValidatedAnswer validateAnswer({
  required String answer,
  required BuiltContext builtContext,
}) {
  final markers = extractNumericMarkers(answer);
  final resolved = builtContext.citedChunkIds(markers);

  final rejected = <RejectedMarker>[];
  final citations = <int>[];

  for (final marker in markers) {
    final chunkId = builtContext.chunkIdForMarker(marker);
    if (chunkId == null || !resolved.contains(chunkId)) {
      rejected.add(
        RejectedMarker(
          marker,
          builtContext.passages.map((p) => p.marker).toSet(),
        ),
      );
    } else {
      citations.add(marker);
    }
  }

  return ValidatedAnswer(
    text: answer,
    citations: citations,
    rejectedMarkers: rejected,
    saysNotInNotes: answer.trim().toUpperCase() == notInNotesSentinel,
  );
}

CitationValidation crossCheckCitations({
  required Iterable<int> markers,
  required BuiltContext builtContext,
}) {
  final cited = builtContext.citedChunkIds(markers);
  return validateCitations(
    cited: cited,
    retrieved: builtContext.passages.map((p) => p.chunkId),
  );
}
