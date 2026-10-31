library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:synapse_core/synapse_core.dart';

import '../../app/destinations.dart';
import '../../design/design.dart';
import '../../domain/entities.dart';
import '../../domain/library.dart';
import '../notebook/library_providers.dart';
import '../notebook/note_actions.dart';
import '../notebook/notes_providers.dart';
import '../notebook/save_failure_notice.dart';
import '../notebook/startup_providers.dart';
import 'note_selection.dart';

void enterNoteSelection(WidgetRef ref, String id) {
  if (!ref.read(noteSelectionProvider).isActive) {
    HapticFeedback.selectionClick();
  }
  ref.read(noteSelectionProvider.notifier).select(id);
}

void toggleNoteSelection(WidgetRef ref, String id) {
  ref.read(noteSelectionProvider.notifier).toggle(id);
}

class _SelectableNoteCard extends ConsumerWidget {
  const _SelectableNoteCard({
    required this.selection,
    required this.noteId,
    required this.ink,
    required this.child,
  });

  final NoteSelection selection;

  final String noteId;

  final Color ink;

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Stack(
      clipBehavior: Clip.none,

      fit: StackFit.passthrough,
      children: [
        child,
        if (selection.isActive)
          Positioned(
            top: 0,
            left: 0,
            child: NoteSelectionIndicator(
              selected: selection.contains(noteId),
              ink: ink,
              onTap: () => toggleNoteSelection(ref, noteId),
            ),
          ),
      ],
    );
  }
}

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

  void _toggleSearch() {
    if (_isSearching) {
      _closeSearch();
      return;
    }
    setState(() => _isSearching = true);
  }

  void _closeSearch() {
    if (!_isSearching) return;
    setState(() => _isSearching = false);
    _searchController.clear();
    ref.read(searchProvider.notifier).clear();
    ref.read(searchScopeProvider.notifier).clear();
  }

  Future<bool> _handleBack() async {
    final selection = ref.read(noteSelectionProvider);
    if (selection.isActive) {
      ref.read(noteSelectionProvider.notifier).clear();
      return true;
    }
    if (!_isSearching) return false;
    _closeSearch();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final seeded = ref.watch(demoSeedProvider);
    final notes = ref.watch(notesProvider);

    return BackButtonListener(
      onBackButtonPressed: _handleBack,
      child: Column(
        children: [
          const SaveFailureBanner(),
          if (!_sampleBannerDismissed)
            if (seeded.asData?.value case final count? when count > 0)
              _SampleNotesBanner(
                count: count,
                onDismiss: () => setState(() => _sampleBannerDismissed = true),
              ),
          _SearchBar(
            controller: _searchController,
            isSearching: _isSearching,
            onToggle: _toggleSearch,
            onChanged: (value) =>
                ref.read(searchProvider.notifier).search(value),
          ),
          if (_isSearching) const _ScopeRow(),
          Expanded(
            child: _isSearching
                ? const _SearchResults()
                : _NotesBody(notes: notes),
          ),
        ],
      ),
    );
  }
}

class _ScopeRow extends ConsumerWidget {
  const _ScopeRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = ref.watch(effectiveScopeProvider);
    final tags = ref.watch(allTagsProvider).value ?? const <Tag>[];

    final options = <ScopeOption<SearchScope>>[
      const ScopeOption(label: 'All notes', scope: SearchScope.all),
      for (final tag in tags)
        ScopeOption(label: '#${tag.name}', scope: SearchScope.tag(tag.name)),
    ];

    final selected = options.firstWhere(
      (option) => option.scope == scope,
      orElse: () => options.first,
    );

    return ScopeControl<SearchScope>(
      options: options,
      selected: selected,
      onSelected: (option) =>
          ref.read(searchScopeProvider.notifier).set(option.scope),
    );
  }
}

class _SampleNotesBanner extends StatelessWidget {
  const _SampleNotesBanner({required this.count, required this.onDismiss});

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
      leading: const Icon(LucideIcons.flask_conical),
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
      padding: const EdgeInsets.fromLTRB(
        SynapseSpacing.lg,
        SynapseSpacing.sm,
        SynapseSpacing.sm,
        SynapseSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: isSearching
                ? TextField(
                    controller: controller,
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'Search your notes…',
                      labelText: 'Search your notes',
                      prefixIcon: Icon(LucideIcons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(
                          Radius.circular(SynapseRadius.xxl),
                        ),
                      ),
                    ),
                    onChanged: onChanged,
                  )
                : Text(
                    'Your notes, searched by word and by meaning at once.',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
          ),
          IconButton(
            icon: Icon(isSearching ? LucideIcons.x : LucideIcons.search),
            tooltip: isSearching ? 'Close search' : 'Search',
            onPressed: onToggle,
          ),
        ],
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

    return _NoteList(notes: notes.value);
  }
}

class _NoteList extends ConsumerWidget {
  const _NoteList({required this.notes});

  final List<Note>? notes;

  Future<void> _deleteNote(
    BuildContext context,
    WidgetRef ref,
    Note note,
  ) async {
    ref.read(noteSelectionProvider.notifier).clear();
    final deleted = await confirmAndDeleteNote(context, ref, note);
    if (!deleted) return;
    if (!context.mounted) return;

    context.go(const NotesListDestination().location);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = this.notes;
    final selection = ref.watch(noteSelectionProvider);
    return Column(
      children: [
        const _PendingIndexBanner(),
        Expanded(
          child: notes == null
              ? const Center(child: CircularProgressIndicator())
              : notes.isEmpty
              ? const _EmptyState(
                  icon: LucideIcons.file_plus,
                  title: 'No notes yet',
                  message:
                      'Write your first note. It is chunked and indexed on this '
                      'device, then you can search it and ask questions about it.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SynapseSpacing.sm,
                  ),
                  itemCount: notes.length,
                  itemBuilder: (context, index) {
                    final note = notes[index];
                    final selected = selection.contains(note.id);
                    final tone = SynapsePaperTone.byId(note.paper);
                    final card = NoteCard(
                      title: note.displayTitle,

                      preview: NotePreview.of(note.body),
                      paper: tone,
                      semanticsHint: selection.isActive
                          ? (selected ? 'Deselect note' : 'Select note')
                          : null,

                      onTap: selection.isActive
                          ? () => toggleNoteSelection(ref, note.id)
                          : () => context.push(
                              NoteDestination(id: note.id).location,
                            ),

                      onLongPressRecognized: selection.isActive
                          ? null
                          : () => enterNoteSelection(ref, note.id),

                      onDelete: () => _deleteNote(context, ref, note),
                      onShare: () {
                        ref.read(noteSelectionProvider.notifier).clear();
                        shareNote(context, ref, note);
                      },
                    );
                    return _SelectableNoteCard(
                      selection: selection,
                      noteId: note.id,
                      ink: tone.ink,
                      child: card,
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _SearchResults extends ConsumerWidget {
  const _SearchResults();

  Future<void> _delete(BuildContext context, WidgetRef ref, Note note) async {
    ref.read(noteSelectionProvider.notifier).clear();
    final deleted = await confirmAndDeleteNote(context, ref, note);
    if (!deleted) return;
    await ref.read(searchProvider.notifier).rerun();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final search = ref.watch(searchProvider);
    final notes = ref.watch(notesProvider).value;

    if (search.hasError) return _ErrorState(message: '${search.error}');

    final results = search.value;
    if (results == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final query = results.query;
    final ranked = _rankedNotes(results, notes);
    final selection = ref.watch(noteSelectionProvider);

    final answering =
        results.query.trim() == ref.read(searchProvider.notifier).query.trim();

    if (ranked == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (!answering && ranked.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (answering && results.isUnsearched) {
      return const _EmptyState(
        icon: LucideIcons.search,
        title: 'Search your notes',
        message:
            'Type a word or a phrase. Results are ranked by relevance and '
            'open the note they came from.',
      );
    }
    if (answering && ranked.isEmpty) {
      return _EmptyState(
        icon: LucideIcons.search_x,
        title: 'No matches',
        message:
            'Nothing in your notes matches “${results.query}”. Try different '
            'words, or a phrase you remember writing.',
      );
    }

    if (selection.isActive) {
      final visible = {for (final note in ranked) note.id};
      if (selection.ids.any((id) => !visible.contains(id))) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!ref.context.mounted) return;
          ref.read(noteSelectionProvider.notifier).retainOnly(visible);
        });
      }
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: SynapseSpacing.sm),
      itemCount: ranked.length,
      itemBuilder: (context, index) {
        final note = ranked[index];
        final hit = _bestHit(results, note.id);
        final selected = selection.contains(note.id);
        final tone = SynapsePaperTone.byId(note.paper);
        final card = NoteCard(
          title: note.displayTitle,
          preview: NotePreview.of(note.body),
          paper: tone,

          snippet: hit == null
              ? null
              : CardSnippet(
                  hit.text,
                  marks: [
                    for (final mark in hit.marksForQuery(query))
                      TextRange(
                        start: mark.start - hit.start,
                        end: mark.end - hit.start,
                      ),
                  ],
                ),

          caption: hit == null
              ? null
              : 'Matched on ${hit.matchReason} · '
                    '${hit.score.toStringAsFixed(3)}',
          semanticsHint: selection.isActive
              ? (selected ? 'Deselect note' : 'Select note')
              : null,

          onTap: selection.isActive
              ? () => toggleNoteSelection(ref, note.id)
              : () => context.push(
                  hit == null
                      ? NoteDestination(id: note.id).location
                      : '${NoteDestination(id: note.id).location}'
                            '?start=${hit.start}&end=${hit.end}',
                ),
          onLongPressRecognized: selection.isActive
              ? null
              : () => enterNoteSelection(ref, note.id),

          onDelete: () => _delete(context, ref, note),
          onShare: () {
            ref.read(noteSelectionProvider.notifier).clear();
            shareNote(context, ref, note);
          },
        );
        return _SelectableNoteCard(
          selection: selection,
          noteId: note.id,
          ink: tone.ink,
          child: card,
        );
      },
    );
  }
}

List<Note>? _rankedNotes(SearchResults? results, List<Note>? notes) {
  if (results == null || notes == null) return null;
  final byId = <String, Note>{for (final note in notes) note.id: note};
  final seen = <String>{};
  return [
    for (final hit in results.passages)
      if (byId[hit.noteId] case final note?)
        if (seen.add(hit.noteId)) note,
  ];
}

RetrievedPassage? _bestHit(SearchResults? results, String noteId) {
  if (results == null) return null;
  for (final hit in results.passages) {
    if (hit.noteId == noteId) return hit;
  }
  return null;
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
    final colors = context.synapseColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: SynapseSpacing.huge),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: SynapseSizing.glyphLg,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(height: SynapseSpacing.lg),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: SynapseSpacing.sm),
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
      icon: LucideIcons.circle_alert,
      title: 'Something went wrong',
      message: message,
    );
  }
}
