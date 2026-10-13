library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/failure.dart';
import '../design/design.dart';
import '../domain/entities.dart';
import '../injection.dart';
import '../presentation/notebook/indexing_providers.dart';
import '../presentation/notebook/notes_providers.dart';
import 'destinations.dart';
import 'note_delete.dart';

class NoteEditorScreen extends ConsumerStatefulWidget {
  const NoteEditorScreen({
    required this.noteId,
    this.highlightStart,
    this.highlightEnd,
    super.key,
  });

  final String noteId;

  final int? highlightStart;

  final int? highlightEnd;

  static bool isNew(String noteId) => noteId == newNoteSegment;

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

enum _LoadState { loading, ready, missing, failed }

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen> {
  late final TextEditingController _title;
  late final TextEditingController _body;
  Timer? _debounce;
  Note? _note;
  _LoadState _state = _LoadState.loading;
  String _failureMessage = '';

  @override
  void initState() {
    super.initState();
    _title = TextEditingController();
    _body = TextEditingController();
    _title.addListener(_scheduleSave);
    _body.addListener(_scheduleSave);
    unawaited(_load());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (NoteEditorScreen.isNew(widget.noteId)) {
      await _create();
      return;
    }
    final result = await ref
        .read(noteRepositoryProvider)
        .getNote(widget.noteId);
    if (!mounted) return;

    if (result.failureOrNull case final NoteNotFoundFailure _) {
      setState(() => _state = _LoadState.missing);
      return;
    }
    if (result.failureOrNull case final failure?) {
      _fail(failure.userMessage);
      return;
    }
    final note = result.valueOrNull;
    if (note == null) {
      setState(() => _state = _LoadState.missing);
      return;
    }
    _adopt(note);
  }

  Future<void> _create() async {
    final note = await ref.read(notesProvider.notifier).createNote();
    if (!mounted) return;

    context.pushReplacement(NoteDestination(id: note.id).location);
  }

  void _adopt(Note note) {
    _note = note;
    _title.text = note.title;
    _body.text = note.body;
    _selectCitedSpan();
    setState(() => _state = _LoadState.ready);
  }

  void _selectCitedSpan() {
    final start = widget.highlightStart;
    final end = widget.highlightEnd;
    if (start == null || end == null) return;
    final length = _body.text.length;
    _body.selection = TextSelection(
      baseOffset: start.clamp(0, length),
      extentOffset: end.clamp(0, length),
    );
  }

  void _fail(String message) {
    setState(() {
      _failureMessage = message;
      _state = _LoadState.failed;
    });
  }

  void _scheduleSave() {
    if (_state != _LoadState.ready) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), _save);
  }

  Future<void> _save() async {
    final note = _note;
    if (note == null) return;
    final updated = Note(
      id: note.id,
      title: _title.text,
      body: _body.text,
      updatedAt: DateTime.now(),
      createdAt: note.createdAt,
    );
    await ref.read(noteRepositoryProvider).saveNote(updated);
    _note = updated;

    final container = ref.container;
    requestReindex(
      indexer: ref.read(backgroundIndexerProvider),
      refreshPendingCount: () =>
          container.invalidate(pendingIndexCountProvider),
    );

    await ref.read(notesProvider.notifier).reload();
  }

  Future<void> _saveAndClose() async {
    _debounce?.cancel();
    await _save();
    if (!mounted) return;

    if (context.canPop()) {
      context.pop();
    } else {
      context.go(const NotesListDestination().location);
    }
  }

  Future<void> _delete() async {
    final note = _note;
    if (note == null) return;
    final confirmed = await confirmNoteDeletion(context, note);
    if (!confirmed || !mounted) return;
    _debounce?.cancel();
    await ref.read(notesProvider.notifier).delete(note.id);
    if (!mounted) return;
    context.go(const NotesListDestination().location);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_appBarTitle),
        actions: [
          if (!NoteEditorScreen.isNew(widget.noteId))
            IconButton(
              icon: const Icon(Icons.delete_outline),

              tooltip: 'Delete note',
              onPressed: _state == _LoadState.ready ? _delete : null,
            ),
          IconButton(
            icon: const Icon(Icons.check),
            tooltip: 'Save and close',
            onPressed: _saveAndClose,
          ),
        ],
      ),
      body: switch (_state) {
        _LoadState.loading => const Center(child: CircularProgressIndicator()),
        _LoadState.missing => const _EditorMessage(
          icon: Icons.search_off,
          title: 'Note not found',
          message:
              'This note is not in your notebook. It may have been deleted, or '
              'the link may be out of date.',
        ),
        _LoadState.failed => _EditorMessage(
          icon: Icons.error_outline,
          title: 'Something went wrong',
          message: _failureMessage,
        ),
        _LoadState.ready => _EditorBody(
          title: _title,
          body: _body,
          highlightStart: widget.highlightStart,
        ),
      },
    );
  }

  String get _appBarTitle {
    if (_state != _LoadState.ready) return 'Note';
    return _title.text.trim().isEmpty ? 'Untitled note' : 'Edit note';
  }
}

class _EditorBody extends StatelessWidget {
  const _EditorBody({
    required this.title,
    required this.body,
    this.highlightStart,
  });

  final TextEditingController title;
  final TextEditingController body;

  final int? highlightStart;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: SynapseSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: SynapseSizing.tapTargetMin,
            ),
            child: TextField(
              controller: title,

              decoration: const InputDecoration(
                hintText: 'Title',
                labelText: 'Note title',
                border: InputBorder.none,
              ),
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const Divider(),
          if (highlightStart != null)
            Padding(
              padding: const EdgeInsets.only(bottom: SynapseSpacing.sm),
              child: Text(
                'Opened at the cited passage.',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
          Expanded(
            child: TextField(
              controller: body,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              keyboardType: TextInputType.multiline,
              decoration: const InputDecoration(
                hintText: 'Write a note…',
                labelText: 'Note body',
                border: InputBorder.none,
              ),
            ),
          ),
          const _IndexStatusBar(),
        ],
      ),
    );
  }
}

class _EditorMessage extends StatelessWidget {
  const _EditorMessage({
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

class _IndexStatusBar extends ConsumerWidget {
  const _IndexStatusBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingIndexCountProvider);
    final theme = Theme.of(context);
    final colors = context.synapseColors;

    return pending.maybeWhen(
      data: (count) => Padding(
        padding: const EdgeInsets.only(bottom: SynapseSpacing.md),
        child: Row(
          children: [
            Icon(
              count == 0 ? Icons.check_circle_outline : Icons.sync,
              size: SynapseSizing.glyphSm,
              color: count == 0 ? colors.primary : colors.onSurfaceVariant,
            ),
            const SizedBox(width: SynapseSpacing.sm),
            Text(
              count == 0
                  ? 'Indexed — searchable by meaning'
                  : '$count passage${count == 1 ? '' : 's'} awaiting embedding',
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
      ),
      orElse: () => const SizedBox(height: SynapseSpacing.xxxl),
    );
  }
}
