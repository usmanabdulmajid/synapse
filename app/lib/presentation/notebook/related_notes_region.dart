library;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:synapse_core/synapse_core.dart';

import '../../app/app_router.gr.dart';
import '../../design/design.dart';
import '../../domain/entities.dart';
import '../../l10n/failure_text.dart';
import '../../l10n/l10n.dart';
import 'note_actions.dart';
import 'notes_providers.dart';
import 'related_notes_providers.dart';

String nearDuplicateLabel(AppLocalizations l10n) => l10n.notebookNearlySameNote;

@immutable
final class RelatedCardItem {
  const RelatedCardItem({required this.note, required this.isNearDuplicate});

  final Note note;

  final bool isNearDuplicate;
}

const EdgeInsets relatedNotesPadding = EdgeInsets.fromLTRB(
  SynapseSpacing.lg,
  SynapseSpacing.lg,
  SynapseSpacing.lg,
  SynapseSpacing.xxl,
);

class RelatedNotesRegion extends ConsumerWidget {
  const RelatedNotesRegion({required this.noteId, super.key});

  final String noteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final related = ref.watch(relatedNotesProvider(noteId));
    final notes = ref.watch(notesProvider).value;

    if (related.hasError) {
      return Padding(
        padding: relatedNotesPadding,
        child: InlineNotice(
          message: errorMessage(context.l10n, related.error),
          tone: NoticeTone.error,
        ),
      );
    }

    final entries = related.value;

    if (entries == null || notes == null) {
      return Padding(
        padding: relatedNotesPadding,
        child: InlineNotice(message: context.l10n.notebookLookingForRelated),
      );
    }

    final notesById = <String, Note>{for (final note in notes) note.id: note};
    final items = <RelatedCardItem>[
      for (final entry in entries)
        if (notesById[entry.noteId] case final note?)
          RelatedCardItem(note: note, isNearDuplicate: entry.isNearDuplicate),
    ];

    if (items.isEmpty) {
      return Padding(
        padding: relatedNotesPadding,
        child: InlineNotice(message: context.l10n.notebookNoRelatedYet),
      );
    }

    return ListView.builder(
      padding: relatedNotesPadding,
      itemCount: items.length,
      itemBuilder: (context, index) => _card(context, ref, items[index]),
    );
  }

  Widget _card(BuildContext context, WidgetRef ref, RelatedCardItem item) {
    final note = item.note;
    return NoteCard(
      title: note.displayTitle,

      caption: item.isNearDuplicate ? nearDuplicateLabel(context.l10n) : null,

      preview: NotePreview.of(note.body),
      paper: SynapsePaperTone.byId(note.paper),

      onTap: () => context.router.root.push(NoteEditorRoute(noteId: note.id)),

      onDelete: () => _delete(context, ref, note),
      onLongPress: () => _delete(context, ref, note),
      onShare: () => shareNote(context, ref, note),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Note note) async {
    final deleted = await confirmAndDeleteNote(context, ref, note);
    if (!deleted) return;
    if (!context.mounted) return;
    ref.invalidate(relatedNotesProvider(noteId));
  }
}
