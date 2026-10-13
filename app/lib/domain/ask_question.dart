library;

import 'dart:async';

import 'package:synapse_core/synapse_core.dart';

import '../core/failure.dart';
import 'entities.dart';
import 'repositories.dart';

sealed class AskEvent {
  const AskEvent();
}

class AnswerDelta extends AskEvent {
  const AnswerDelta(this.text);

  final String text;
}

class AnswerSources extends AskEvent {
  const AnswerSources({required this.passages, required this.usedNoteIds});

  final List<RetrievedPassage> passages;

  final Set<String> usedNoteIds;
}

class AnswerComplete extends AskEvent {
  const AnswerComplete(this.answer);

  final Answer answer;
}

class AnswerFailed extends AskEvent {
  const AnswerFailed(this.failure);

  final Failure failure;
}

class AskQuestion {
  AskQuestion({
    required this.repository,
    required this.vectorSearch,
    required this.llm,
    required this.embedder,
    this.promptBuilder = const AnswerPromptBuilder(),
    this.retrievalLimit = 8,
  });

  final NoteRepository repository;

  final VectorSearch vectorSearch;

  final LlmProvider llm;

  final EmbeddingProvider embedder;

  final AnswerPromptBuilder promptBuilder;

  final int retrievalLimit;

  Stream<AskEvent> call(String question) async* {
    final trimmed = question.trim();
    if (trimmed.isEmpty) {
      yield const AnswerFailed(StorageFailure('empty question'));
      return;
    }

    final List<RetrievedPassage> passages;
    try {
      passages = await _retrieve(trimmed);
    } on Object catch (error) {
      yield AnswerFailed(ProviderFailure('retrieval failed: $error'));
      return;
    }

    final builtContext = promptBuilder.contextBuilder.build([
      for (final passage in passages)
        ContextCandidate(
          chunkId: passage.chunkId,
          noteId: passage.noteId,
          text: passage.text,
        ),
    ]);

    final usable = <RetrievedPassage>[
      for (final passage in passages)
        if (builtContext.passages.any((p) => p.chunkId == passage.chunkId))
          passage,
    ];

    yield AnswerSources(
      passages: usable,
      usedNoteIds: {for (final passage in usable) passage.noteId},
    );

    if (usable.isEmpty) {
      yield const AnswerComplete(
        Answer(text: notInNotesSentinel, citations: [], isStreaming: false),
      );
      return;
    }

    final prompt = promptBuilder.build(
      question: trimmed,
      passages: [
        for (final passage in usable)
          ContextCandidate(
            chunkId: passage.chunkId,
            noteId: passage.noteId,
            text: passage.text,
          ),
      ],
    );

    final buffer = StringBuffer();
    Failure? failure;
    await for (final chunk in llm.streamCompletion(prompt)) {
      if (chunk.isErr) {
        failure = chunk.failureOrNull;
        break;
      }
      final piece = chunk.valueOrNull ?? '';
      if (piece.isEmpty) continue;
      buffer.write(piece);
      yield AnswerDelta(piece);
    }

    final rawText = buffer.toString();

    if (failure != null && rawText.trim().isEmpty) {
      yield AnswerFailed(failure);
      return;
    }

    final validated = validateAnswer(
      answer: rawText,
      builtContext: builtContext,
    );

    yield AnswerComplete(
      Answer(
        text: validated.text,
        citations: _toCitations(validated, builtContext, usable),
        isStreaming: false,
        rejectedMarkers: [
          for (final rejected in validated.rejectedMarkers) rejected.marker,
        ],
      ),
    );

    if (failure != null) {
      yield AnswerFailed(failure);
    }
  }

  Future<List<RetrievedPassage>> _retrieve(String question) async {
    final keywordResult = await repository.searchKeyword(
      question,
      limit: retrievalLimit,
    );
    final keywordHits = keywordResult.valueOrNull ?? const <RetrievedPassage>[];

    var vectorHits = const <RetrievedPassage>[];
    final embedding = await embedder.embedOne(question);
    if (embedding.isOk) {
      final vector = embedding.valueOrNull;
      if (vector != null && vector.isNotEmpty) {
        final hits = await vectorSearch.search(vector, limit: retrievalLimit);
        vectorHits = [
          for (final hit in hits)
            RetrievedPassage(
              chunkId: hit.chunkId,
              noteId: hit.noteId,
              text: hit.text,
              start: hit.start,
              end: hit.end,
              score: hit.score,
              vectorRank: hit.rank,
            ),
        ];
      }
    }

    if (vectorHits.isEmpty) return keywordHits;
    if (keywordHits.isEmpty) return vectorHits;

    final byId = <String, RetrievedPassage>{
      for (final hit in keywordHits) hit.chunkId: hit,
      for (final hit in vectorHits) hit.chunkId: hit,
    };
    final fused = reciprocalRankFusion([
      [for (final hit in keywordHits) hit.chunkId],
      [for (final hit in vectorHits) hit.chunkId],
    ], limit: retrievalLimit);

    final keywordRank = <String, int>{
      for (final hit in keywordHits) hit.chunkId: hit.keywordRank ?? 0,
    };
    final vectorRank = <String, int>{
      for (final hit in vectorHits) hit.chunkId: hit.vectorRank ?? 0,
    };

    return [
      for (final scored in fused)
        if (byId[scored.id] case final hit?)
          RetrievedPassage(
            chunkId: hit.chunkId,
            noteId: hit.noteId,
            text: hit.text,
            start: hit.start,
            end: hit.end,
            score: scored.score,
            vectorRank: vectorRank[hit.chunkId] == 0
                ? null
                : vectorRank[hit.chunkId],
            keywordRank: keywordRank[hit.chunkId] == 0
                ? null
                : keywordRank[hit.chunkId],
          ),
    ];
  }

  List<Citation> _toCitations(
    ValidatedAnswer validated,
    BuiltContext builtContext,
    List<RetrievedPassage> passages,
  ) {
    final byChunk = {for (final passage in passages) passage.chunkId: passage};
    final citations = <Citation>[];
    for (final marker in validated.citations) {
      final chunkId = builtContext.chunkIdForMarker(marker);
      if (chunkId == null) continue;
      final passage = byChunk[chunkId];
      if (passage == null) continue;
      citations.add(
        Citation(
          marker: marker,
          chunkId: chunkId,
          noteId: passage.noteId,
          start: passage.start,
          end: passage.end,
          snippet: passage.text,
        ),
      );
    }
    return citations;
  }
}
