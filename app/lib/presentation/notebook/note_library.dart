library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/design.dart';
import '../../domain/library.dart';
import 'library_providers.dart';
import 'notebook_delete.dart';

class NoteLibraryRegion extends ConsumerStatefulWidget {
  const NoteLibraryRegion({required this.noteId, super.key});

  final String noteId;

  @override
  ConsumerState<NoteLibraryRegion> createState() => _NoteLibraryRegionState();
}

class _NoteLibraryRegionState extends ConsumerState<NoteLibraryRegion> {
  final _newTag = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _newTag.dispose();
    super.dispose();
  }

  Future<void> _addTag() async {
    final name = _newTag.text.trim().toLowerCase();
    if (name.isEmpty || _busy) return;
    setState(() => _busy = true);
    final current =
        ref.read(tagsOnNoteProvider(widget.noteId)).value ?? const <Tag>[];
    final names = {for (final tag in current) tag.name, name};
    await ref.read(libraryActionsProvider).setTags(widget.noteId, names);
    if (!mounted) return;
    _newTag.clear();
    setState(() => _busy = false);
  }

  Future<void> _removeTag(Tag tag) async {
    if (_busy) return;
    setState(() => _busy = true);
    final current =
        ref.read(tagsOnNoteProvider(widget.noteId)).value ?? const <Tag>[];
    final names = {
      for (final other in current)
        if (other.name != tag.name) other.name,
    };
    await ref.read(libraryActionsProvider).setTags(widget.noteId, names);
    if (!mounted) return;
    setState(() => _busy = false);
  }

  Future<void> _moveTo(String? notebookId) async {
    if (_busy) return;
    setState(() => _busy = true);
    await ref
        .read(libraryActionsProvider)
        .setNotebook(widget.noteId, notebookId);
    if (!mounted) return;
    setState(() => _busy = false);
  }

  Future<void> _deleteNotebook(Notebook notebook) async {
    final confirmed = await confirmNotebookDeletion(context, notebook);
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    await ref.read(libraryActionsProvider).removeNotebook(notebook.id);
    if (!mounted) return;
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tags = ref.watch(tagsOnNoteProvider(widget.noteId));
    final notebooks = ref.watch(notebooksProvider);

    if (tags.hasError) {
      return InlineNotice(
        tone: NoticeTone.error,
        message: 'Your tags could not be read: ${tags.error}',
      );
    }
    if (notebooks.hasError) {
      return InlineNotice(
        tone: NoticeTone.error,
        message: 'Your notebooks could not be read: ${notebooks.error}',
      );
    }

    final tagList = tags.value ?? const <Tag>[];
    final notebookList = notebooks.value ?? const <Notebook>[];
    final notebookId = ref.watch(notebookOfNoteProvider(widget.noteId));
    final notebook = notebookList
        .where((candidate) => candidate.id == notebookId)
        .firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: SynapseSpacing.sm,
          runSpacing: SynapseSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final tag in tagList)
              Semantics(
                selected: true,
                child: FilterChip(
                  label: Text('#${tag.name}'),
                  selected: true,
                  onSelected: (_) => _removeTag(tag),
                  tooltip: 'Remove the tag ${tag.name}',
                ),
              ),
            SizedBox(
              width: SynapseSizing.fieldSm,
              child: TextField(
                controller: _newTag,
                decoration: const InputDecoration(
                  hintText: 'Add a tag…',
                  labelText: 'Add a tag',
                  isDense: true,
                ),
                onSubmitted: (_) => _addTag(),
              ),
            ),
            TextButton.icon(
              onPressed: _busy ? null : _addTag,
              icon: const Icon(LucideIcons.plus),
              label: const Text('Tag'),
            ),
          ],
        ),
        const SizedBox(height: SynapseSpacing.sm),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String?>(
                key: ValueKey<String?>('notebook-${notebookId ?? 'none'}'),
                initialValue: notebookId,
                decoration: const InputDecoration(
                  labelText: 'Notebook',
                  isDense: true,
                ),

                icon: const Icon(LucideIcons.chevron_down),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('No notebook'),
                  ),
                  for (final entry in notebookList)
                    DropdownMenuItem<String?>(
                      value: entry.id,
                      child: Text(entry.name),
                    ),
                ],
                onChanged: _busy ? null : _moveTo,
              ),
            ),
            if (notebook != null)
              Padding(
                padding: const EdgeInsets.only(left: SynapseSpacing.sm),
                child: TextButton.icon(
                  onPressed: _busy ? null : () => _deleteNotebook(notebook),
                  icon: const Icon(LucideIcons.trash),
                  label: Text('Delete “${notebook.name}”'),
                ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: SynapseSpacing.xs),
          child: Text(
            notebook == null
                ? 'Not in a notebook. Every note is searchable whether or not '
                      'it is filed.'
                : 'In “${notebook.name}”. Deleting that notebook keeps this '
                      'note and moves it to All notes.',
            style: theme.textTheme.labelSmall,
          ),
        ),
      ],
    );
  }
}
