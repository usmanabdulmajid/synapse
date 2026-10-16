library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../injection.dart';

class ExportInventory {
  const ExportInventory({required this.notes});

  final int notes;

  @override
  String toString() => 'ExportInventory($notes notes)';
}

final exportInventoryProvider = FutureProvider<ExportInventory>((ref) async {
  final repository = ref.watch(noteRepositoryProvider);
  final notes = await repository.listNotes();
  return ExportInventory(
    notes: notes.getOrElse((failure) => throw failure.userMessage).length,
  );
});
