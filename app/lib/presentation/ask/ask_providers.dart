library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/failure.dart';
import '../../design/design.dart';
import '../../domain/ask_question.dart';
import '../../domain/entities.dart';
import '../../injection.dart';

class AskState {
  const AskState({
    this.question = '',
    this.answerText = '',
    this.citations = const [],
    this.sources = const [],
    this.rejectedMarkers = const [],
    this.failure,
    this.isStreaming = false,
    this.hasAsked = false,
  });

  final String question;

  final String answerText;

  final List<Citation> citations;

  final List<RetrievedPassage> sources;

  final List<int> rejectedMarkers;

  final Failure? failure;

  final bool isStreaming;

  final bool hasAsked;

  bool get isNotInNotes =>
      answerText.trim().toUpperCase().contains('NOT_IN_NOTES');

  bool get isUncited =>
      !isStreaming && answerText.trim().isNotEmpty && citations.isEmpty;

  bool get hasRejectedMarkers => rejectedMarkers.isNotEmpty;

  bool get isGrounded => citations.isNotEmpty && rejectedMarkers.isEmpty;

  AnswerVerdict get verdict {
    if (isNotInNotes && !isStreaming) return AnswerVerdict.refusal;
    if (rejectedMarkers.isNotEmpty) return AnswerVerdict.ungrounded;
    if (isUncited) return AnswerVerdict.uncited;
    return AnswerVerdict.cited;
  }

  AskState copyWith({
    String? question,
    String? answerText,
    List<Citation>? citations,
    List<RetrievedPassage>? sources,
    List<int>? rejectedMarkers,
    Failure? failure,
    bool clearFailure = false,
    bool? isStreaming,
    bool? hasAsked,
  }) => AskState(
    question: question ?? this.question,
    answerText: answerText ?? this.answerText,
    citations: citations ?? this.citations,
    sources: sources ?? this.sources,
    rejectedMarkers: rejectedMarkers ?? this.rejectedMarkers,
    failure: clearFailure ? null : (failure ?? this.failure),
    isStreaming: isStreaming ?? this.isStreaming,
    hasAsked: hasAsked ?? this.hasAsked,
  );
}

class AskNotifier extends Notifier<AskState> {
  StreamSubscription<AskEvent>? _subscription;

  @override
  AskState build() {
    ref.onDispose(() {
      _subscription?.cancel();
    });
    return const AskState();
  }

  Future<void> ask(String question) async {
    final trimmed = question.trim();
    if (trimmed.isEmpty) return;

    await _subscription?.cancel();
    state = AskState(question: trimmed, isStreaming: true, hasAsked: true);

    final AskQuestion ask;
    try {
      ask = await ref.read(askQuestionProvider.future);
    } on Object catch (error) {
      state = state.copyWith(
        isStreaming: false,
        failure: StorageFailure('could not start the ask flow: $error'),
      );
      return;
    }

    _subscription = ask(trimmed).listen(
      (event) {
        switch (event) {
          case AnswerSources(:final passages):
            state = state.copyWith(sources: passages);
          case AnswerDelta(:final text):
            state = state.copyWith(answerText: state.answerText + text);
          case AnswerComplete(:final answer):
            state = state.copyWith(
              answerText: answer.text,
              citations: answer.citations,
              rejectedMarkers: answer.rejectedMarkers,
              isStreaming: false,
            );
          case AnswerFailed(:final failure):
            state = state.copyWith(isStreaming: false, failure: failure);
        }
      },
      onError: (Object error) {
        state = state.copyWith(
          isStreaming: false,
          failure: ProviderFailure('$error'),
        );
      },
    );
  }

  void reset() {
    unawaited(_subscription?.cancel());
    _subscription = null;
    state = const AskState();
  }
}

final askProvider = NotifierProvider<AskNotifier, AskState>(AskNotifier.new);
