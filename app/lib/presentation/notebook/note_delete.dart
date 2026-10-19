library;

import 'package:flutter/material.dart';

import '../../domain/entities.dart';

Future<bool> confirmNoteDeletion(BuildContext context, Note note) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete this note?'),
      content: Text(
        '"${note.displayTitle}" and its index entries will be removed. '
        'This cannot be undone.',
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
