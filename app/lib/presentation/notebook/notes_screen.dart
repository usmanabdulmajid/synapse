library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities.dart';
import '../../app/note_editor_screen.dart';
import 'notes_providers.dart';
import 'startup_providers.dart';

class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key});

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  final _searchController = TextEditingController();
  bool _isSearching = false;
  bool _sampleBannerDismissed = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seeded = ref.watch(demoSeedProvider);
    final notes = ref.watch(notesProvider);

    return Column(
      children: [
        if (!_sampleBannerDismissed)
          if (seeded.asData?.value case final count? when count > 0)
            _SampleNotebookBanner(
              count: count,
              onDismiss: () => setState(() => _sampleBannerDismissed = true),
            ),
        _SearchBar(
          controller: _searchController,
          isSearching: _isSearching,
          onToggle: () {
            setState(() => _isSearching = !_isSearching);
            if (!_isSearching) {
              _searchController.clear();
              ref.read(searchProvider.notifier).clear();
            }
          },
          onChanged: (value) => ref.read(searchProvider.notifier).search(value),
        ),
        Expanded(
          child: _isSearching
              ? const _SearchResults()
              : _NotesBody(notes: notes),
        ),
        _NewNoteButton(onCreated: _openEditor),
      ],
    );
  }

  Future<void> _openEditor(String noteId) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => NoteEditorScreen(noteId: noteId)),
    );
    await ref.read(notesProvider.notifier).reload();
  }
}

class _SampleNotebookBanner extends StatelessWidget {
  const _SampleNotebookBanner({required this.count, required this.onDismiss});

  final int count;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return MaterialBanner(
      content: Text(
        'Loaded $count sample notes so there is something to search. They are '
        'ordinary notes — edit or delete them freely, or clear them from '
        'Settings.',
      ),
      leading: const Icon(Icons.science_outlined),
      actions: [TextButton(onPressed: onDismiss, child: const Text('Got it'))],
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.isSearching,
    required this.onToggle,
    required this.onChanged,
  });

  final TextEditingController controller;
  final bool isSearching;
  final VoidCallback onToggle;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: isSearching
                ? TextField(
                    controller: controller,
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'Search your notes…',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: onChanged,
                  )
                : Text(
                    'Your notes, searchable by keyword today and by meaning as '
                    'they are indexed.',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
          ),
          IconButton(
            icon: Icon(isSearching ? Icons.close : Icons.search),
            tooltip: isSearching ? 'Close search' : 'Search',
            onPressed: onToggle,
          ),
        ],
      ),
    );
  }
}

class _NewNoteButton extends ConsumerWidget {
  const _NewNoteButton({required this.onCreated});

  final Future<void> Function(String noteId) onCreated;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: () async {
            final note = await ref.read(notesProvider.notifier).createNote();
            await onCreated(note.id);
          },
          icon: const Icon(Icons.add),
          label: const Text('New note'),
        ),
      ),
    );
  }
}

class _NotesBody extends StatelessWidget {
  const _NotesBody({required this.notes});

  final AsyncValue<List<Note>> notes;

  @override
  Widget build(BuildContext context) {
    if (notes.hasError) return _ErrorState(message: '${notes.error}');
    final list = notes.value;
    if (list == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return _NoteList(notes: list);
  }
}

class _NoteList extends ConsumerWidget {
  const _NoteList({required this.notes});

  final List<Note> notes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (notes.isEmpty) {
      return const _EmptyState(
        icon: Icons.note_add_outlined,
        title: 'No notes yet',
        message:
            'Write your first note. It is chunked and indexed on this device, '
            'then you can search it and ask questions about it.',
      );
    }

    return Column(
      children: [
        const _PendingIndexBanner(),
        Expanded(
          child: ListView.separated(
            itemCount: notes.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final note = notes[index];
              return ListTile(
                title: Text(
                  note.displayTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  note.preview,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => NoteEditorScreen(noteId: note.id),
                    ),
                  );
                  await ref.read(notesProvider.notifier).reload();
                },
                onLongPress: () => _confirmDelete(context, ref, note),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Note note,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this note?'),
        content: Text(
          '"${note.displayTitle}" and its index entries will be removed. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      await ref.read(notesProvider.notifier).delete(note.id);
    }
  }
}

class _SearchResults extends ConsumerWidget {
  const _SearchResults();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(searchProvider);

    return results.when(
      data: (hits) {
        if (hits.isEmpty) {
          return const _EmptyState(
            icon: Icons.search,
            title: 'Search your notes',
            message:
                'Type a word or a phrase. Results are ranked by relevance and '
                'open the note they came from.',
          );
        }
        return ListView.separated(
          itemCount: hits.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) => _SearchHitTile(hit: hits[index]),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _ErrorState(message: '$error'),
    );
  }
}

class _SearchHitTile extends StatelessWidget {
  const _SearchHitTile({required this.hit});

  final RetrievedPassage hit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      title: Text(
        hit.text,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodyMedium,
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          'matched on ${hit.matchReason} · score '
          '${hit.score.toStringAsFixed(3)}',
          style: theme.textTheme.labelSmall,
        ),
      ),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => NoteEditorScreen(
            noteId: hit.noteId,
            highlightStart: hit.start,
            highlightEnd: hit.end,
          ),
        ),
      ),
    );
  }
}

class _PendingIndexBanner extends ConsumerWidget {
  const _PendingIndexBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingIndexCountProvider);
    return pending.maybeWhen(
      data: (count) {
        if (count == 0) return const SizedBox.shrink();
        return MaterialBanner(
          content: Text(
            '$count passage${count == 1 ? '' : 's'} still to be indexed. '
            'They are searchable by keyword now.',
          ),
          actions: const [SizedBox.shrink()],
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 48, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return _EmptyState(
      icon: Icons.error_outline,
      title: 'Something went wrong',
      message: message,
    );
  }
}
