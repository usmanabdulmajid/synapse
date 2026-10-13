library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../injection.dart';

class ExportInventory {
  const ExportInventory({required this.notes, required this.notebooks});

  final int notes;

  final int notebooks;

  @override
  String toString() => 'ExportInventory($notes notes, $notebooks notebooks)';
}

final exportInventoryProvider = FutureProvider<ExportInventory>((ref) async {
  final repository = ref.watch(noteRepositoryProvider);
  final notes = await repository.listNotes();
  final notebooks = await repository.listNotebooks();
  return ExportInventory(
    notes: notes.getOrElse((failure) => throw failure.userMessage).length,
    notebooks: notebooks
        .getOrElse((failure) => throw failure.userMessage)
        .length,
  );
});
