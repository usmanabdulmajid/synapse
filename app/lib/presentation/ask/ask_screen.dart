library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities.dart';
import '../../injection.dart';
import 'ask_providers.dart';
import '../../app/note_editor_screen.dart';

class AskScreen extends ConsumerStatefulWidget {
  const AskScreen({super.key});

  @override
  ConsumerState<AskScreen> createState() => _AskScreenState();
}

class _AskScreenState extends ConsumerState<AskScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(askProvider);
    final theme = Theme.of(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            controller: _controller,
            textInputAction: TextInputAction.send,
            onSubmitted: (value) => _ask(value),
            decoration: InputDecoration(
              hintText: 'Ask your notes a question…',
              prefixIcon: const Icon(Icons.help_outline),
              suffixIcon: IconButton(
                icon: const Icon(Icons.send),
                tooltip: 'Ask',
                onPressed: () => _ask(_controller.text),
              ),
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        const _ProviderNotice(),
        Expanded(
          child: !state.hasAsked
              ? const _AskEmptyState()
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    if (state.failure case final failure?)
                      _FailureCard(message: failure.userMessage),
                    _AnswerCard(state: state),
                    if (state.hasRejectedMarkers)
                      _UngroundedWarning(markers: state.rejectedMarkers),
                    if (state.sources.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Text('Sources', style: theme.textTheme.titleSmall),
                      const SizedBox(height: 8),
                      for (final passage in state.sources)
                        _SourceTile(
                          passage: passage,
                          citations: state.citations
                              .where((c) => c.chunkId == passage.chunkId)
                              .toList(),
                        ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  void _ask(String question) {
    if (question.trim().isEmpty) return;
    ref.read(askProvider.notifier).ask(question);
  }
}

class _ProviderNotice extends ConsumerWidget {
  const _ProviderNotice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final llm = ref.watch(activeLlmProvider);
    final theme = Theme.of(context);

    return llm.maybeWhen(
      data: (provider) {
        final isExtractive = provider.providerId == 'extractive-demo';
        if (!isExtractive) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            children: [
              Icon(
                Icons.science_outlined,
                size: 16,
                color: theme.colorScheme.outline,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Demo mode: answers are extracted from your notes, not '
                  'generated. Add an API key in Settings for a written answer.',
                  style: theme.textTheme.labelSmall,
                ),
              ),
            ],
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _AnswerCard extends StatelessWidget {
  const _AnswerCard({required this.state});

  final AskState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (state.isNotInNotes && !state.isStreaming) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.search_off, color: theme.colorScheme.outline),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Your notes do not answer this. Nothing was generated, '
                  'because the answer would not have come from them.',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              state.answerText.isEmpty && state.isStreaming
                  ? 'Thinking…'
                  : state.answerText,
              style: theme.textTheme.bodyLarge,
            ),
            if (state.isStreaming) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
            if (state.isUncited) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.help_outline,
                    size: 16,
                    color: theme.colorScheme.error,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This answer cites no passage, so it cannot be traced '
                      'back to a note.',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _UngroundedWarning extends StatelessWidget {
  const _UngroundedWarning({required this.markers});

  final List<int> markers;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.report_gmailerrorred, color: theme.colorScheme.error),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Part of this answer cites ${markers.length == 1 ? 'a passage' : 'passages'} '
                '${markers.map((m) => '[$m]').join(', ')} that '
                '${markers.length == 1 ? 'was' : 'were'} never in the notes '
                'searched. Treat those claims as unsupported.',
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({required this.passage, required this.citations});

  final RetrievedPassage passage;
  final List<Citation> citations;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final marker = citations.isEmpty ? null : citations.first.marker;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          radius: 14,
          child: Text(
            marker == null ? '–' : '$marker',
            style: theme.textTheme.labelSmall,
          ),
        ),
        title: Text(
          passage.text,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall,
        ),
        subtitle: Text(
          'matched on ${passage.matchReason}',
          style: theme.textTheme.labelSmall,
        ),
        onTap: marker == null
            ? null
            : () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => NoteEditorScreen(
                    noteId: passage.noteId,
                    highlightStart: passage.start,
                    highlightEnd: passage.end,
                  ),
                ),
              ),
      ),
    );
  }
}

class _AskEmptyState extends StatelessWidget {
  const _AskEmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.forum_outlined,
              size: 48,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text('Ask your notebook', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Answers are built only from your own notes, and every answer '
              'links back to the passage it came from. If your notes do not '
              'cover it, you will be told that instead of a guess.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _FailureCard extends StatelessWidget {
  const _FailureCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: theme.colorScheme.error),
            const SizedBox(width: 12),
            Expanded(child: Text(message, style: theme.textTheme.bodySmall)),
          ],
        ),
      ),
    );
  }
}
