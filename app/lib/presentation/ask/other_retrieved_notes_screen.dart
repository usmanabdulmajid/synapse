library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:auto_route/auto_route.dart';

import '../../app/app_router.gr.dart';
import '../../l10n/l10n.dart';
import '../../app/back.dart';
import '../../app/destinations.dart';
import '../../design/design.dart';
import '../notebook/notes_providers.dart';
import 'ask_providers.dart';
import 'ask_sources.dart';

@RoutePage()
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
        leading: SynapseBackButton(
          tooltip: context.l10n.askBack,

          onPressed: () => handleBack(context.router.root),
        ),
        title: Text(
          destinationTitle(
            context.l10n,
            const OtherRetrievedNotesDestination(),
          ),
        ),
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
                    context.l10n,

                    onTap: source.note == null
                        ? null
                        : () => context.router.root.push(
                            NoteEditorRoute(
                              noteId: source.passage.noteId,
                              highlightStart: source.passage.start,
                              highlightEnd: source.passage.end,
                              highlightAttachmentId:
                                  source.passage.attachmentId,
                            ),
                          ),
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
    final message = !asked
        ? context.l10n.askAskQuestionSeePassagesBehindIts
        : failed && !hasSources
        ? context.l10n.askAnswerIncompleteBody
        : hasSources && hasCited
        ? context.l10n.askAllPassagesInSourcesBody
        : context.l10n.askThereNoOtherRetrievedPassagesAnswer;

    return EmptyState(
      icon: LucideIcons.file_search,
      title: context.l10n.askNoOtherRetrievedNotes,
      message: message,
    );
  }
}
