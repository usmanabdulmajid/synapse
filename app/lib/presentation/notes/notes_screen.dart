library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:synapse_core/synapse_core.dart';
import 'package:auto_route/auto_route.dart';

import '../../app/app_router.gr.dart';
import '../../app/destinations.dart';
import '../../design/design.dart';
import '../../l10n/failure_text.dart';
import '../../l10n/l10n.dart';
import '../match_label.dart';
import '../../domain/entities.dart';
import '../../domain/library.dart';
import '../notebook/library_providers.dart';
import '../notebook/note_actions.dart';
import '../notebook/notes_providers.dart';
import '../notebook/save_failure_notice.dart';
import '../notebook/startup_providers.dart';
import 'note_selection.dart';

const Key noteSearchControl = Key('notes-search');

EdgeInsets noteListPadding(BuildContext context) => EdgeInsets.fromLTRB(
  SynapseSpacing.sm,
  SynapseSpacing.none,
  SynapseSpacing.sm,
  MediaQuery.paddingOf(context).bottom + SynapseSpacing.xxl,
);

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

@RoutePage()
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
          if (_isSearching)
            _SearchField(
              controller: _searchController,
              onClose: _toggleSearch,
              onChanged: (value) =>
                  ref.read(searchProvider.notifier).search(value),
            )
          else
            _LibraryHeader(count: notes.value?.length, onSearch: _toggleSearch),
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
      ScopeOption(label: context.l10n.notesAllNotes, scope: SearchScope.all),
      for (final tag in tags)
        ScopeOption(
          label: context.l10n.notesTagScopeLabel(tag.name),
          scope: SearchScope.tag(tag.name),
        ),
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
      content: Text(context.l10n.notesSampleLoaded(count)),
      leading: const Icon(LucideIcons.flask_conical),
      actions: [
        TextButton(onPressed: onDismiss, child: Text(context.l10n.notesGot)),
      ],
    );
  }
}

class _LibraryHeader extends StatelessWidget {
  const _LibraryHeader({required this.count, required this.onSearch});

  final int? count;

  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;
    final quiet = theme.textTheme.labelSmall?.copyWith(
      color: colors.onSurfaceVariant,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        SynapseSpacing.lg,
        SynapseSpacing.sm,
        SynapseSpacing.lg,
        SynapseSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(context.l10n.notesLibraryTitle, style: quiet),
              const Spacer(),
              if (count case final count?)
                Text(context.l10n.notesLibraryCount(count), style: quiet),
            ],
          ),
          const SizedBox(height: SynapseSpacing.sm),

          Semantics(
            key: noteSearchControl,

            container: true,
            button: true,
            label: context.l10n.notesSearchLabel,
            onTap: onSearch,

            child: Tooltip(
              message: context.l10n.notesSearchAction,
              child: InkWell(
                onTap: onSearch,
                borderRadius: BorderRadius.circular(SynapseRadius.md),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: SynapseSizing.tapTargetMin,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        LucideIcons.search,
                        size: SynapseSizing.glyphMd,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: SynapseSpacing.md),
                      Text(
                        context.l10n.notesSearchLabel,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onClose,
    required this.onChanged,
  });

  final TextEditingController controller;
  final VoidCallback onClose;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.synapseColors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        SynapseSpacing.lg,
        SynapseSpacing.sm,
        SynapseSpacing.sm,
        SynapseSpacing.sm,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.all(
            Radius.circular(SynapseRadius.xxl),
          ),
          border: Border.all(color: colors.borderInteractive),
        ),

        child: Semantics(
          label: context.l10n.notesSearchLabel,
          textField: true,
          child: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(
              hintText: context.l10n.notesSearchLabel,
              hintStyle: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: colors.onSurfaceVariant),
              prefixIcon: Icon(
                LucideIcons.search,
                color: colors.onSurfaceVariant,
              ),
              suffixIcon: IconButton(
                icon: const Icon(LucideIcons.x),
                tooltip: context.l10n.notesCloseSearch,
                onPressed: onClose,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                vertical: SynapseSpacing.md,
              ),
            ),
            onChanged: onChanged,
          ),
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
    if (notes.hasError) {
      return _ErrorState(message: errorMessage(context.l10n, notes.error));
    }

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

    context.router.root.navigatePath(const NotesListDestination().location);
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
              ? _EmptyState(
                  icon: LucideIcons.file_plus,
                  title: context.l10n.notesNoNotesYet,
                  message: context.l10n.notesEmptyBody,
                )
              : ListView.builder(
                  padding: noteListPadding(context),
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
                          ? (selected
                                ? context.l10n.notesDeselectNote
                                : context.l10n.notesSelectNote)
                          : null,

                      onTap: selection.isActive
                          ? () => toggleNoteSelection(ref, note.id)
                          : () => context.router.root.push(
                              NoteEditorRoute(noteId: note.id),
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

    if (search.hasError) {
      return _ErrorState(
        message: errorMessage(context.l10n, search.error),
        onRetry: () => ref.read(searchProvider.notifier).rerun(),
      );
    }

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
      return _EmptyState(
        icon: LucideIcons.search,
        title: context.l10n.notesSearchLabel,
        message: context.l10n.notesSearchEmptyBody,
      );
    }
    if (answering && ranked.isEmpty) {
      return _EmptyState(
        icon: LucideIcons.search_x,
        title: context.l10n.notesNoMatches,
        message: context.l10n.notesNoMatchesBody(results.query),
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
      padding: noteListPadding(context),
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
              : CardSnippet.fromPassage(
                  hit.text,

                  source: _sourcePassageFor(note, hit),
                  marks: [
                    for (final mark in hit.marksForQuery(query))
                      TextRange(
                        start: mark.start - hit.start,
                        end: mark.end - hit.start,
                      ),
                  ],
                ),

          caption: hit == null ? null : matchLabelFor(context.l10n, hit),
          semanticsHint: selection.isActive
              ? (selected
                    ? context.l10n.notesDeselectNote
                    : context.l10n.notesSelectNote)
              : null,

          onTap: selection.isActive
              ? () => toggleNoteSelection(ref, note.id)
              : () => context.router.root.push(
                  NoteEditorRoute(
                    noteId: note.id,
                    highlightStart: hit?.start,
                    highlightEnd: hit?.end,
                    highlightAttachmentId: hit?.attachmentId,
                  ),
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

String? _sourcePassageFor(Note note, RetrievedPassage hit) {
  if (hit.attachmentId != null) return null;
  if (hit.start < 0 || hit.end < hit.start || hit.end > note.body.length) {
    return null;
  }
  return note.body.substring(hit.start, hit.end);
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
          content: Text(context.l10n.notesPendingIndex(count)),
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
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;

  final Widget? action;

  @override
  Widget build(BuildContext context) =>
      EmptyState(icon: icon, title: title, message: message, action: action);
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, this.onRetry});

  final String message;

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return _EmptyState(
      icon: LucideIcons.circle_alert,
      title: context.l10n.notesSomethingWentWrong,
      message: message,
      action: onRetry == null
          ? null
          : TextButton(
              onPressed: onRetry,
              child: Text(context.l10n.actionRetry),
            ),
    );
  }
}
