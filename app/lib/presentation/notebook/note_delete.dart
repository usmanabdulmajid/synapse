library;

import 'package:flutter/material.dart';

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
      title: Text(count == 1 ? 'Delete this note?' : 'Delete $count notes?'),
      content: Text(
        count == 1
            ? '"${notes.single.displayTitle}" and its index entries will be '
                  'removed. This cannot be undone.'
            : '$count notes and their index entries will be removed. This '
                  'cannot be undone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),

        Semantics(
          button: true,
          label: 'Delete',
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
