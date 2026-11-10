library;

import '../../core/failure_exception.dart';
import '../../injection.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    notes: notes.getOrElse((failure) => throw FailureException(failure)).length,
  );
});
