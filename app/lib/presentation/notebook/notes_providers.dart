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

class SearchResults {
  const SearchResults({required this.query, required this.passages});

  final String query;

  final List<RetrievedPassage> passages;

  bool get isUnsearched => query.trim().isEmpty;

  @override
  String toString() => 'SearchResults("$query", ${passages.length} passages)';
}

class SearchNotifier extends AsyncNotifier<SearchResults> {
  String _query = '';

  @override
  Future<SearchResults> build() async {
    final query = _query;
    if (query.trim().isEmpty) {
      return const SearchResults(query: '', passages: <RetrievedPassage>[]);
    }
    final passages = await ref.watch(passageSearchProvider)(query);
    return SearchResults(query: query, passages: passages);
  }

  void search(String query) {
    _query = query;
    ref.invalidateSelf();
  }

  void clear() {
    _query = '';
    ref.invalidateSelf();
  }
}

final searchProvider = AsyncNotifierProvider<SearchNotifier, SearchResults>(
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
