library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/design.dart';
import '../../domain/library.dart';
import 'library_providers.dart';
import 'note_tag_picker.dart';

class NoteLibraryRegion extends ConsumerStatefulWidget {
  const NoteLibraryRegion({required this.noteId, super.key});

  final String noteId;

  @override
  ConsumerState<NoteLibraryRegion> createState() => _NoteLibraryRegionState();
}

class _NoteLibraryRegionState extends ConsumerState<NoteLibraryRegion> {
  bool _busy = false;

  Future<void> _openPicker() => showNoteTagPicker(context, widget.noteId);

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

    if (tags.hasError && !tags.hasValue) {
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

            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: SynapseSizing.tapTargetMin,
              ),
              child: FilterChip(
                label: Text('#${tag.name}'),
                selected: true,
                onSelected: (_) => _removeTag(tag),
                tooltip: 'Remove the tag ${tag.name}',
              ),
            ),
          ),

        ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: SynapseSizing.tapTargetMin,
          ),
          child: TextButton.icon(
            onPressed: _busy ? null : _openPicker,
            icon: const Icon(LucideIcons.plus),
            label: const Text('Add'),
          ),
        ),
      ],
    );
  }
}
