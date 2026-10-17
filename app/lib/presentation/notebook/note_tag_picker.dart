library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/design.dart';
import '../../domain/library.dart';
import 'library_providers.dart';

Future<void> showNoteTagPicker(BuildContext context, String noteId) {
  return showModalBottomSheet<void>(
    context: context,

    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => NoteTagPickerSheet(noteId: noteId),
  );
}

class NoteTagPickerSheet extends ConsumerStatefulWidget {
  const NoteTagPickerSheet({required this.noteId, super.key});

  final String noteId;

  @override
  ConsumerState<NoteTagPickerSheet> createState() => _NoteTagPickerSheetState();
}

class _NoteTagPickerSheetState extends ConsumerState<NoteTagPickerSheet> {
  final _query = TextEditingController();

  bool _busy = false;

  String? _failure;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _apply(Iterable<String> names) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failure = null;
    });
    final result = await ref
        .read(libraryActionsProvider)
        .setTags(widget.noteId, names);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _failure = result.failureOrNull?.userMessage;
    });
  }

  Future<void> _add(String name, List<Tag> onNote) {
    final next = {for (final tag in onNote) tag.name}..add(name);
    return _apply(next);
  }

  Future<void> _remove(String name, List<Tag> onNote) {
    final next = {for (final tag in onNote) tag.name}..remove(name);
    return _apply(next);
  }

  void _close() => Navigator.of(context).maybePop();

  Widget _detachControl(String name, List<Tag> onNote) {
    final colors = context.synapseColors;
    return SizedBox(
      width: SynapseSizing.tapTargetMin,
      height: SynapseSizing.tapTargetMin,
      child: IconButton(
        onPressed: _busy ? null : () => _remove(name, onNote),
        padding: EdgeInsets.zero,
        tooltip: 'Remove #$name',
        icon: Container(
          width: SynapseSizing.controlSm,
          height: SynapseSizing.controlSm,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.surfaceSoft,
            border: Border.all(color: colors.error),
          ),
          child: Icon(
            LucideIcons.minus,
            size: SynapseSizing.glyphSm,
            color: colors.error,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onNote = ref.watch(tagsOnNoteProvider(widget.noteId));
    final library = ref.watch(allTagsProvider);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: SynapseSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Tags', style: theme.textTheme.titleMedium),
                  ),

                  SizedBox(
                    width: SynapseSizing.tapTargetMin,
                    height: SynapseSizing.tapTargetMin,
                    child: IconButton(
                      onPressed: _close,
                      tooltip: 'Close the tag picker',
                      icon: const Icon(LucideIcons.x),
                    ),
                  ),
                ],
              ),
              TextField(
                controller: _query,
                autofocus: false,
                decoration: const InputDecoration(
                  labelText: 'Search or create a tag',
                  hintText: 'Search or create a tag…',
                  isDense: true,
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: SynapseSpacing.md),
              ..._contents(theme, onNote, library),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final query = _query.text.trim();
    if (query.isEmpty) return;
    if (_busy) return;
    final onNote =
        ref.read(tagsOnNoteProvider(widget.noteId)).value ?? const <Tag>[];
    await _add(query, onNote);
    if (!mounted) return;
    _query.clear();
    setState(() {});
  }

  List<Widget> _contents(
    ThemeData theme,
    AsyncValue<List<Tag>> onNote,
    AsyncValue<List<Tag>> library,
  ) {
    final onNoteTags = onNote.value;
    final everyTag = library.value;

    if (onNoteTags == null || everyTag == null) {
      final error = onNote.error ?? library.error;
      if (error != null) {
        return [
          InlineNotice(
            tone: NoticeTone.error,
            message: 'Your tags could not be read: $error',
          ),
        ];
      }
      return const [
        Padding(
          padding: EdgeInsets.all(SynapseSpacing.xl),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }

    final selected = {for (final tag in onNoteTags) tag.name};
    final query = _query.text.trim().toLowerCase();
    final matches = [
      for (final tag in everyTag)
        if (query.isEmpty || tag.name.contains(query)) tag,
    ];

    final creates =
        query.isNotEmpty && !everyTag.any((tag) => tag.name == query);

    return [
      if (_failure != null) ...[
        InlineNotice(tone: NoticeTone.error, message: _failure!),
        const SizedBox(height: SynapseSpacing.md),
      ],
      if (everyTag.isEmpty && !creates)
        Text(
          'No tags yet. Type a name above to make the first one.',
          style: theme.textTheme.bodyMedium,
        ),
      if (matches.isNotEmpty)
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final tag in matches)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text('#${tag.name}'),
                  trailing: _detachControl(tag.name, onNoteTags),
                  onTap: selected.contains(tag.name) || _busy
                      ? null
                      : () => _add(tag.name, onNoteTags),
                ),
            ],
          ),
        ),
      if (creates)
        ListTile(
          leading: const Icon(LucideIcons.plus),
          title: Text('Create #${_query.text.trim()}'),
          onTap: _busy ? null : _submit,
        ),
    ];
  }
}
