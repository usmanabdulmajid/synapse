library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/entities.dart';
import '../injection.dart';
import '../presentation/notebook/indexing_providers.dart';
import '../presentation/notebook/notes_providers.dart';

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

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen> {
  late final TextEditingController _title;
  late final TextEditingController _body;
  Timer? _debounce;
  Note? _note;
  bool _loaded = false;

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
    final result = await ref
        .read(noteRepositoryProvider)
        .getNote(widget.noteId);
    final note = result.valueOrNull;
    if (!mounted) return;
    if (note == null) {
      setState(() => _loaded = true);
      return;
    }
    _note = note;
    _title.text = note.title;
    _body.text = note.body;
    setState(() => _loaded = true);
  }

  void _scheduleSave() {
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

    requestReindex(
      indexer: ref.read(backgroundIndexerProvider),
      refreshPendingCount: () => ref.invalidate(pendingIndexCountProvider),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_title.text.trim().isEmpty ? 'Untitled note' : 'Edit note'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            tooltip: 'Save and close',
            onPressed: () async {
              _debounce?.cancel();
              await _save();
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _title,
              style: Theme.of(context).textTheme.titleLarge,
              decoration: const InputDecoration(
                hintText: 'Title',
                border: InputBorder.none,
              ),
            ),
            const Divider(),
            Expanded(
              child: TextField(
                controller: _body,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                keyboardType: TextInputType.multiline,
                decoration: const InputDecoration(
                  hintText: 'Write a note…',
                  border: InputBorder.none,
                ),
              ),
            ),
            const _IndexStatusBar(),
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

    return pending.maybeWhen(
      data: (count) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            Icon(
              count == 0 ? Icons.check_circle_outline : Icons.sync,
              size: 16,
              color: count == 0
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outline,
            ),
            const SizedBox(width: 8),
            Text(
              count == 0
                  ? 'Indexed — searchable by meaning'
                  : '$count passage${count == 1 ? '' : 's'} awaiting embedding',
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
      ),
      orElse: () => const SizedBox(height: 28),
    );
  }
}
