library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/destinations.dart';
import '../../design/design.dart';
import '../notebook/notes_providers.dart';
import 'ask_providers.dart';
import 'ask_sources.dart';

class OtherRetrievedNotesScreen extends ConsumerWidget {
  const OtherRetrievedNotesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(askProvider);
    final notes = ref.watch(notesProvider).value;
    final cited = citedSources(state, notes);
    final other = uncitedSources(state, notes);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrow_left),
          tooltip: 'Back',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(const AskDestination().location);
            }
          },
        ),
        title: Text(const OtherRetrievedNotesDestination().displayTitle),
      ),
      body: state.isStreaming
          ? const Center(child: CircularProgressIndicator())
          : other.isEmpty
          ? _EmptyOtherNotes(
              asked: state.hasAsked,
              hasSources: state.sources.isNotEmpty,
              hasCited: cited.isNotEmpty,
              failed: state.failure != null,
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                SynapseSpacing.lg,
                SynapseSpacing.lg,
                SynapseSpacing.lg,
                SynapseSpacing.xxl,
              ),
              itemCount: other.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(height: SynapseSpacing.md),
              itemBuilder: (context, index) {
                final source = other[index];
                return AnswerSourceCard(
                  source: source.toAnswerSource(
                    onTap: source.note == null
                        ? null
                        : () => context.go(source.location),
                  ),
                );
              },
            ),
    );
  }
}

class _EmptyOtherNotes extends StatelessWidget {
  const _EmptyOtherNotes({
    required this.asked,
    required this.hasSources,
    required this.hasCited,
    required this.failed,
  });

  final bool asked;

  final bool hasSources;

  final bool hasCited;

  final bool failed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;

    final message = !asked
        ? 'Ask a question to see the passages behind its answer.'
        : failed && !hasSources
        ? 'The answer did not finish, so there are no retrieved passages to '
              'show.'
        : hasSources && hasCited
        ? 'All the retrieved passages used for this answer are already shown '
              'in Sources.'
        : 'There are no other retrieved passages for this answer.';

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: SynapseSpacing.huge),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              LucideIcons.file_search,
              size: SynapseSizing.glyphLg,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(height: SynapseSpacing.lg),
            Text(
              'No other retrieved notes',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: SynapseSpacing.sm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
