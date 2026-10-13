library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities.dart';
import '../../injection.dart';
import 'indexing_providers.dart';

class NotesNotifier extends AsyncNotifier<List<Note>> {
  @override
  Future<List<Note>> build() async {
    final result = await ref.watch(noteRepositoryProvider).listNotes();
    return result.getOrElse((failure) => throw failure.userMessage);
  }

  Future<void> reload() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final result = await ref.read(noteRepositoryProvider).listNotes();
      return result.getOrElse((failure) => throw failure.userMessage);
    });
  }

  Future<Note> createNote() async {
    final now = DateTime.now();
    final note = Note(
      id: const Uuid().v4(),
      title: '',
      body: '',
      updatedAt: now,
      createdAt: now,
    );
    await ref.read(noteRepositoryProvider).saveNote(note);

    requestReindex(
      indexer: ref.read(backgroundIndexerProvider),
      refreshPendingCount: () => ref.invalidate(pendingIndexCountProvider),
    );
    await reload();
    return note;
  }

  Future<void> save(Note note) async {
    await ref.read(noteRepositoryProvider).saveNote(note);
    requestReindex(
      indexer: ref.read(backgroundIndexerProvider),
      refreshPendingCount: () => ref.invalidate(pendingIndexCountProvider),
    );
    await reload();
  }

  Future<void> delete(String id) async {
    await ref.read(noteRepositoryProvider).deleteNote(id);
    await reload();
  }
}

final notesProvider = AsyncNotifierProvider<NotesNotifier, List<Note>>(
  NotesNotifier.new,
);

class SearchNotifier extends AsyncNotifier<List<RetrievedPassage>> {
  String _query = '';

  String get query => _query;

  @override
  Future<List<RetrievedPassage>> build() async => const <RetrievedPassage>[];

  Future<void> search(String query) async {
    _query = query;
    if (query.trim().isEmpty) {
      state = const AsyncValue.data(<RetrievedPassage>[]);
      return;
    }
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(noteRepositoryProvider);
      final keyword = await repository.searchKeyword(query, limit: 30);
      if (keyword.isErr) throw keyword.failureOrNull!.userMessage;

      final hits = keyword.valueOrNull ?? const <RetrievedPassage>[];

      return hits;
    });
  }

  void clear() {
    _query = '';
    state = const AsyncValue.data(<RetrievedPassage>[]);
  }
}

final searchProvider =
    AsyncNotifierProvider<SearchNotifier, List<RetrievedPassage>>(
      SearchNotifier.new,
    );

final pendingIndexCountProvider = FutureProvider<int>((ref) async {
  final repository = ref.watch(noteRepositoryProvider);

  ref.watch(activeEmbeddingProviderProvider);
  final result = await repository.pendingChunks(limit: 1000);
  return result
      .map((chunks) => chunks.length)
      .getOrElse((failure) => throw failure.userMessage);
});
