library;

import '../../core/failure_exception.dart';
import '../../domain/related_notes.dart';
import '../../injection.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:synapse_core/synapse_core.dart';

const int relatedNotesLimit = 3;

final relatedNotesUseCaseProvider = Provider<RelatedNotes>((ref) {
  return RelatedNotes(
    repository: ref.watch(noteRepositoryProvider),
    vectorSearch: ref.watch(vectorSearchProvider),
    limit: relatedNotesLimit,
  );
});

final relatedNotesProvider = FutureProvider.family<List<RelatedNote>, String>((
  ref,
  noteId,
) async {
  final result = await ref.watch(relatedNotesUseCaseProvider)(noteId);
  return result.getOrElse((failure) => throw FailureException(failure));
});
