library;

import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../domain/entities.dart';

Future<bool> confirmNoteDeletion(BuildContext context, Note note) =>
    confirmNotesDeletion(context, [note]);

Future<bool> confirmNotesDeletion(
  BuildContext context,
  List<Note> notes,
) async {
  assert(notes.isNotEmpty, 'a deletion confirmation needs at least one note');
  final count = notes.length;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(
        count == 1
            ? context.l10n.notebookDeleteNote
            : context.l10n.notebookDeleteNotes(count),
      ),
      content: Text(
        count == 1
            ? context.l10n.notebookDeleteNoteBody(notes.single.displayTitle)
            : context.l10n.notebookDeleteNotesBody(count),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(context.l10n.notebookCancel),
        ),

        Semantics(
          button: true,
          label: context.l10n.notebookDelete,
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.notebookDelete),
          ),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
