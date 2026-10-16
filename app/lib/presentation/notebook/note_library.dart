library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/design.dart';
import '../../domain/library.dart';
import 'library_providers.dart';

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

  @override
  Widget build(BuildContext context) {
    final tags = ref.watch(tagsOnNoteProvider(widget.noteId));

    if (tags.hasError) {
      return InlineNotice(
        tone: NoticeTone.error,
        message: 'Your tags could not be read: ${tags.error}',
      );
    }

    final tagList = tags.value ?? const <Tag>[];

    return Wrap(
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
    );
  }
}
