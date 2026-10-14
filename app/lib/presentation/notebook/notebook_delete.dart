library;

import 'package:flutter/material.dart';

import '../../domain/library.dart';

String notebookDeletionMessage(Notebook notebook) {
  final count = notebook.noteCount;
  if (count == 0) {
    return '“${notebook.name}” is empty. Deleting it removes the notebook and '
        'nothing else.';
  }
  return 'Deleting “${notebook.name}” does not delete its $count '
      'note${count == 1 ? '' : 's'}. They stay in your notebook and move to '
      'All notes, where you can still find them.';
}

Future<bool> confirmNotebookDeletion(
  BuildContext context,
  Notebook notebook,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Delete “${notebook.name}”?'),
      content: Text(notebookDeletionMessage(notebook)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),

          child: const Text('Delete notebook'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
