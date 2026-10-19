library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities.dart';
import '../../domain/note_sharing.dart';
import '../../injection.dart';
import 'note_delete.dart';
import 'notes_providers.dart';

Future<bool> confirmAndDeleteNote(
  BuildContext context,
  WidgetRef ref,
  Note note,
) async {
  final confirmed = await confirmNoteDeletion(context, note);
  if (!confirmed) return false;
  await ref.read(notesProvider.notifier).delete(note.id);
  return true;
}

Future<void> shareNote(BuildContext context, WidgetRef ref, Note note) async {
  final outcome = await ref
      .read(noteSharerProvider)
      .share(title: note.displayTitle, body: note.body);
  if (outcome is! NoteShareFailed) return;
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(outcome.message)));
}
