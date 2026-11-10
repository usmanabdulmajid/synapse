library;

import '../../core/failure.dart';
import '../../design/design.dart';
import '../../domain/library.dart';
import '../../l10n/failure_text.dart';
import '../../l10n/l10n.dart';
import 'library_providers.dart';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> showNoteTagPicker(BuildContext context, String noteId) {
  return showModalBottomSheet<void>(
    context: context,

    isScrollControlled: true,
    showDragHandle: true,

    builder: (sheetContext) => SystemUiRegion(
      style: modalSheetSystemUiStyle(sheetContext),
      child: NoteTagPickerSheet(noteId: noteId),
    ),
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

  Failure? _failure;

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
      _failure = result.failureOrNull;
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
        tooltip: context.l10n.notebookRemoveTag(name),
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
                    child: Text(
                      context.l10n.notebookTags,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),

                  SizedBox(
                    width: SynapseSizing.tapTargetMin,
                    height: SynapseSizing.tapTargetMin,
                    child: IconButton(
                      onPressed: _close,
                      tooltip: context.l10n.notebookCloseTagPicker,
                      icon: const Icon(LucideIcons.x),
                    ),
                  ),
                ],
              ),
              TextField(
                controller: _query,
                autofocus: false,
                decoration: InputDecoration(
                  labelText: context.l10n.notebookTagPickerLabel,
                  hintText: context.l10n.notebookTagPickerHint,
                  isDense: true,
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: SynapseSpacing.md),
              ..._contents(theme, onNote),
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

  List<Widget> _contents(ThemeData theme, AsyncValue<List<Tag>> onNote) {
    final onNoteTags = onNote.value;

    if (onNoteTags == null) {
      final error = onNote.error;
      if (error != null) {
        return [
          InlineNotice(
            tone: NoticeTone.error,
            message: context.l10n.errorTagsUnreadable,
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

    final query = _query.text.trim().toLowerCase();
    final matches = [
      for (final tag in onNoteTags)
        if (query.isEmpty || tag.name.contains(query)) tag,
    ];

    final creates =
        query.isNotEmpty && !onNoteTags.any((tag) => tag.name == query);

    return [
      if (_failure != null) ...[
        InlineNotice(
          tone: NoticeTone.error,
          message: failureMessage(context.l10n, _failure!),
        ),
        const SizedBox(height: SynapseSpacing.md),
      ],
      if (onNoteTags.isEmpty && !creates)
        Text(context.l10n.notebookNoTagsYet, style: theme.textTheme.bodyMedium),
      if (matches.isNotEmpty)
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final tag in matches)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.l10n.notesTagScopeLabel(tag.name)),
                  trailing: _detachControl(tag.name, onNoteTags),
                ),
            ],
          ),
        ),
      if (creates)
        ListTile(
          leading: const Icon(LucideIcons.plus),
          title: Text(context.l10n.notebookCreateTag(_query.text.trim())),
          onTap: _busy ? null : _submit,
        ),
    ];
  }
}
