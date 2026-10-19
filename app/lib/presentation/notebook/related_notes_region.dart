library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:synapse_core/synapse_core.dart';

import '../../app/destinations.dart';
import '../../design/design.dart';
import '../../domain/entities.dart';
import 'note_actions.dart';
import 'notes_providers.dart';
import 'related_notes_providers.dart';

const String nearDuplicateLabel = 'Nearly the same as this note';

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
          message: '${related.error}',
          tone: NoticeTone.error,
        ),
      );
    }

    final entries = related.value;

    final List<RelatedCardItem>? items;
    if (entries == null || notes == null) {
      items = null;
    } else {
      final notesById = <String, Note>{for (final note in notes) note.id: note};
      items = <RelatedCardItem>[
        for (final entry in entries)
          if (notesById[entry.noteId] case final note?)
            RelatedCardItem(note: note, isNearDuplicate: entry.isNearDuplicate),
      ];
    }

    return AnimatedItemList<RelatedCardItem>(
      items: items,
      idOf: (item) => item.note.id,
      padding: relatedNotesPadding,
      itemBuilder: (context, item, _) => _card(context, ref, item),

      empty: const Padding(
        padding: relatedNotesPadding,
        child: InlineNotice(
          message: 'Nothing else in your notebook is close to this note yet.',
        ),
      ),
      loading: const Padding(
        padding: relatedNotesPadding,
        child: InlineNotice(message: 'Looking for related notes…'),
      ),
    );
  }

  Widget _card(BuildContext context, WidgetRef ref, RelatedCardItem item) {
    final note = item.note;
    return NoteCard(
      title: note.displayTitle,

      caption: item.isNearDuplicate ? nearDuplicateLabel : null,

      preview: NotePreview.of(note.body),
      paper: SynapsePaperTone.byId(note.paper),
      onTap: () => context.go(NoteDestination(id: note.id).location),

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
