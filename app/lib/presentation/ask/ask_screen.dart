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
            SynapseSpacing.lg,
            SynapseSpacing.lg,
            SynapseSpacing.sm,
          ),
          child: _QuestionComposer(
            controller: _controller,
            isStreaming: state.isStreaming,
            onAsk: _ask,
          ),
        ),
        const _ProviderNotice(),
        Expanded(
          child: !state.hasAsked
              ? const _AskEmptyState()
              : ListView(
                  padding: EdgeInsets.fromLTRB(
                    SynapseSpacing.lg,
                    SynapseSpacing.md,
                    SynapseSpacing.lg,
                    bottomInset + SynapseSpacing.xxl,
                  ),
                  children: [
                    if (state.failure case final failure?)
                      _FailureCard(
                        message: failure.userMessage,
                        onRetry: state.isStreaming
                            ? null
                            : () => _ask(_controller.text),
                      ),

                    if (state.answerText.trim().isNotEmpty ||
                        state.citations.isNotEmpty ||
                        state.isStreaming)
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
    final trimmed = question.trim();
    if (trimmed.isEmpty) return;
    if (ref.read(askProvider).isStreaming) return;
    ref.read(askProvider.notifier).ask(trimmed);
  }
}

class _QuestionComposer extends StatelessWidget {
  const _QuestionComposer({
    required this.controller,
    required this.isStreaming,
    required this.onAsk,
  });

  final TextEditingController controller;
  final bool isStreaming;
  final ValueChanged<String> onAsk;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.all(
          Radius.circular(SynapseRadius.xxl),
        ),
        border: Border.all(
          color: colors.outlineHairline,
          width: SynapseGlass.hairline / 2,
        ),
      ),
      child: Semantics(
        label: 'Ask your notes a question',
        textField: true,
        child: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) {
            final canSend = value.text.trim().isNotEmpty && !isStreaming;
            return TextField(
              controller: controller,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              keyboardType: TextInputType.text,
              onSubmitted: (question) {
                if (question.trim().isNotEmpty && !isStreaming) {
                  onAsk(question);
                }
              },
              onTapOutside: (_) => FocusScope.of(context).unfocus(),
              style: theme.textTheme.bodyLarge,
              decoration: InputDecoration(
                hintText: 'Ask your notes a question',
                hintStyle: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.fromLTRB(
                  SynapseSpacing.lg,
                  SynapseSpacing.sm,
                  SynapseSpacing.none,
                  SynapseSpacing.sm,
                ),
                suffixIcon: Padding(
                  padding: const EdgeInsets.only(right: SynapseSpacing.xs),
                  child: IconButton(
                    onPressed: canSend ? () => onAsk(controller.text) : null,
                    tooltip: isStreaming ? 'Answering' : 'Ask',
                    style: IconButton.styleFrom(
                      fixedSize: const Size(
                        SynapseSizing.controlLg,
                        SynapseSizing.controlLg,
                      ),
                      minimumSize: const Size(
                        SynapseSizing.controlLg,
                        SynapseSizing.controlLg,
                      ),
                      padding: EdgeInsets.zero,
                      shape: const CircleBorder(),
                      backgroundColor: canSend
                          ? colors.primaryContainer
                          : colors.surfaceSoft,
                      foregroundColor: canSend
                          ? colors.onPrimaryContainer
                          : colors.onSurfaceVariant,
                      disabledBackgroundColor: colors.surfaceSoft,
                      disabledForegroundColor: colors.onSurfaceVariant,
                    ),
                    icon: isStreaming
                        ? SizedBox(
                            width: SynapseSizing.glyphSm,
                            height: SynapseSizing.glyphSm,
                            child: CircularProgressIndicator(
                              strokeWidth: SynapseSpacing.xs / 2,
                              color: colors.onSurfaceVariant,
                            ),
                          )
                        : const Icon(
                            LucideIcons.send,
                            size: SynapseSizing.glyphSm,
                          ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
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
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          SynapseSpacing.md,
          SynapseSpacing.xs,
          SynapseSpacing.xs,
          SynapseSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.all(
            Radius.circular(SynapseRadius.xxl),
          ),
          border: Border.all(
            color: colors.outlineHairline,
            width: SynapseGlass.hairline / 2,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              LucideIcons.info,
              size: SynapseSizing.glyphSm,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(width: SynapseSpacing.sm),
            Expanded(
              child: Text(
                'Answers are currently extracted directly from your notes. '
                'To see generated answers,',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            TextButton(
              onPressed: () =>
                  context.push(const AnswerGenerationDestination().location),
              style: TextButton.styleFrom(
                minimumSize: const Size(0, SynapseSizing.tapTargetMin),
                padding: const EdgeInsets.symmetric(
                  horizontal: SynapseSpacing.xs,
                ),
                textStyle: theme.textTheme.labelSmall,
                foregroundColor: colors.primary,
              ),
              child: const Text('Add API key'),
            ),
          ],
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
    final colors = context.synapseColors;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: SynapseSpacing.huge,
          vertical: SynapseSpacing.xxl,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                LucideIcons.messages_square,
                size: SynapseSizing.glyphLg - SynapseSizing.glyphSm,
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
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FailureCard extends StatelessWidget {
  const _FailureCard({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;
    return Container(
      padding: const EdgeInsets.all(SynapseSpacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.all(
          Radius.circular(SynapseRadius.xxl),
        ),
        border: Border.all(
          color: colors.outlineHairline,
          width: SynapseGlass.hairline / 2,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            LucideIcons.circle_alert,
            size: SynapseSizing.glyphSm,
            color: colors.error,
          ),
          const SizedBox(width: SynapseSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onCanvas,
                  ),
                ),
                if (onRetry != null) ...[
                  const SizedBox(height: SynapseSpacing.xs),
                  TextButton(
                    onPressed: onRetry,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, SynapseSizing.tapTargetMin),
                      padding: const EdgeInsets.symmetric(
                        horizontal: SynapseSpacing.xs,
                      ),
                      alignment: AlignmentDirectional.centerStart,
                    ),
                    child: const Text('Try again'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
