library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:synapse_core/synapse_core.dart';

import '../design/design.dart';
import '../domain/entities.dart';
import '../presentation/notebook/notes_providers.dart';
import '../presentation/notebook/related_notes_providers.dart';
import 'destinations.dart';

const String nearDuplicateLabel = 'Nearly the same as this note';

class RelatedNotesRegion extends ConsumerWidget {
  const RelatedNotesRegion({required this.noteId, super.key});

  final String noteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final related = ref.watch(relatedNotesProvider(noteId));
    final notes = ref.watch(notesProvider).value ?? const <Note>[];
    final titles = <String, String>{
      for (final note in notes) note.id: note.displayTitle,
    };

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'Related notes',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Text('Related notes', style: theme.textTheme.titleSmall),
          ),
          const SizedBox(height: SynapseSpacing.sm),
          _RegionBody(related: related, titles: titles),
        ],
      ),
    );
  }
}

class _RegionBody extends StatelessWidget {
  const _RegionBody({required this.related, required this.titles});

  final AsyncValue<List<RelatedNote>> related;

  final Map<String, String> titles;

  @override
  Widget build(BuildContext context) {
    if (related.hasError) {
      return InlineNotice(message: '${related.error}', tone: NoticeTone.error);
    }

    final entries = related.value;
    if (entries == null) {
      return const InlineNotice(message: 'Looking for related notes…');
    }

    if (entries.isEmpty) {
      return const InlineNotice(
        message: 'Nothing else in your notebook is close to this note yet.',
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final entry in entries)
          NoteCard(
            title: titles[entry.noteId] ?? entry.noteId,

            subtitle: entry.isNearDuplicate ? nearDuplicateLabel : null,
            onTap: () => context.go(NoteDestination(id: entry.noteId).location),
          ),
      ],
    );
  }
}
