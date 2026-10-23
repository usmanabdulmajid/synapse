library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/destinations.dart';
import '../../design/design.dart';
import '../../injection.dart';
import '../notebook/notes_providers.dart';
import 'ask_providers.dart';
import 'ask_sources.dart';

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
    final notes = ref.watch(notesProvider).value;
    final cited = citedSources(state, notes);
    final other = uncitedSources(state, notes);
    final otherNoteCount = otherRetrievedNoteCount(cited, other);

    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            SynapseSpacing.lg,
            SynapseSpacing.sm,
            SynapseSpacing.lg,
            SynapseSpacing.sm,
          ),
          child: TextField(
            controller: _controller,
            textInputAction: TextInputAction.send,
            onSubmitted: _ask,
            decoration: InputDecoration(
              hintText: 'Ask your notes a question…',

              labelText: 'Ask your notes a question',
              prefixIcon: const Icon(LucideIcons.circle_question_mark),
              suffixIcon: IconButton(
                icon: const Icon(LucideIcons.send),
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
                  padding: EdgeInsets.fromLTRB(
                    SynapseSpacing.lg,
                    SynapseSpacing.sm,
                    SynapseSpacing.lg,
                    bottomInset + SynapseSpacing.xxl,
                  ),
                  children: [
                    if (state.failure case final failure?)
                      _FailureCard(message: failure.userMessage),
                    AnswerPanel(
                      text: state.answerText,
                      verdict: state.verdict,
                      rejectedMarkers: state.rejectedMarkers,
                      sources: [
                        for (final source in cited)
                          source.toAnswerSource(
                            onTap: source.note == null
                                ? null
                                : () => _open(source),
                          ),
                      ],
                      isStreaming: state.isStreaming,
                      otherSourceCount: otherNoteCount,
                      onViewOtherSources: state.isStreaming || other.isEmpty
                          ? null
                          : () => context.push(
                              const OtherRetrievedNotesDestination().location,
                            ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  void _open(AskSource source) {
    context.go(source.location);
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
    final colors = context.synapseColors;

    if (llm.hasError) return const SizedBox.shrink();
    final provider = llm.value;
    if (provider == null) return const SizedBox.shrink();
    if (provider.providerId != 'extractive-demo') {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        SynapseSpacing.lg,
        SynapseSpacing.none,
        SynapseSpacing.lg,
        SynapseSpacing.sm,
      ),
      child: Row(
        children: [
          Icon(
            LucideIcons.flask_conical,
            size: SynapseSizing.glyphSm,
            color: colors.onSurfaceVariant,
          ),
          const SizedBox(width: SynapseSpacing.sm),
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
  }
}

class _AskEmptyState extends StatelessWidget {
  const _AskEmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: SynapseSpacing.huge),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              LucideIcons.messages_square,
              size: SynapseSizing.glyphLg,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(height: SynapseSpacing.lg),
            Text('Ask your notebook', style: theme.textTheme.titleMedium),
            const SizedBox(height: SynapseSpacing.sm),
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
    final colors = context.synapseColors;
    return Card(
      color: colors.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(SynapseSpacing.md),
        child: Row(
          children: [
            Icon(
              LucideIcons.circle_alert,
              size: SynapseSizing.glyphMd,
              color: colors.onErrorContainer,
            ),
            const SizedBox(width: SynapseSpacing.md),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
