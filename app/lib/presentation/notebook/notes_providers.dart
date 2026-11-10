library;

import '../../core/failure_exception.dart';
import '../../domain/entities.dart';
import '../../domain/library.dart';
import '../../injection.dart';
import 'indexing_providers.dart';
import 'library_providers.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

final libraryRevisionProvider = NotifierProvider<LibraryRevision, int>(
  LibraryRevision.new,
);

class LibraryRevision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state = state + 1;
}

class NotesNotifier extends AsyncNotifier<List<Note>> {
  @override
  Future<List<Note>> build() async {
    ref.watch(libraryRevisionProvider);
    final result = await ref.watch(noteRepositoryProvider).listNotes();
    return result.getOrElse((failure) => throw FailureException(failure));
  }

  Future<void> reload() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final result = await ref.read(noteRepositoryProvider).listNotes();
      return result.getOrElse((failure) => throw FailureException(failure));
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
      refreshPendingCount: () => refreshPendingCount(ref),
    );
    await reload();
    return note;
  }

  Future<void> save(Note note) async {
    await ref.read(noteRepositoryProvider).saveNote(note);
    requestReindex(
      indexer: ref.read(backgroundIndexerProvider),
      refreshPendingCount: () => refreshPendingCount(ref),
    );
    await reload();
  }

  Future<bool> delete(String id) async {
    final result = await ref.read(noteRepositoryProvider).deleteNote(id);
    if (result.failureOrNull != null) {
      await reload();
      return false;
    }
    final current = state.value;
    if (current == null) {
      await reload();
      return true;
    }
    state = AsyncData([
      for (final note in current)
        if (note.id != id) note,
    ]);
    return true;
  }
}

final notesProvider = AsyncNotifierProvider<NotesNotifier, List<Note>>(
  NotesNotifier.new,
);

class SearchResults {
  const SearchResults({
    required this.query,
    required this.passages,
    this.scope = SearchScope.all,
  });

  final String query;

  final List<RetrievedPassage> passages;

  final SearchScope scope;

  bool get isUnsearched => query.trim().isEmpty;

  @override
  String toString() =>
      'SearchResults("$query", ${passages.length} passages, $scope)';
}

class SearchNotifier extends AsyncNotifier<SearchResults> {
  String _query = '';

  String get query => _query;

  @override
  Future<SearchResults> build() async {
    final query = _query;
    final scope = ref.watch(effectiveScopeProvider);
    if (query.trim().isEmpty) {
      return const SearchResults(query: '', passages: <RetrievedPassage>[]);
    }

    final ids = await ref.watch(noteRepositoryProvider).noteIdsForScope(scope);
    final inScope = ids.getOrElse((failure) => throw FailureException(failure));

    final passages = await ref.watch(passageSearchProvider)(
      query,
      noteIds: inScope,
    );
    return SearchResults(query: query, passages: passages, scope: scope);
  }

  void search(String query) {
    _query = query;
    ref.invalidateSelf();
  }

  Future<void> rerun() async {
    ref.invalidateSelf();
    await future.then<void>((_) {}, onError: (Object _) {});
  }

  void clear() {
    _query = '';
    ref.invalidateSelf();
  }
}

final searchProvider = AsyncNotifierProvider<SearchNotifier, SearchResults>(
  SearchNotifier.new,
);

void refreshPendingCount(Ref ref) {
  if (!ref.mounted) return;
  ref.invalidate(pendingIndexCountProvider);
}

final pendingIndexCountProvider = FutureProvider<int>((ref) async {
  final repository = ref.watch(noteRepositoryProvider);

  ref.watch(activeEmbeddingProviderProvider);

  ref.watch(libraryRevisionProvider);
  final result = await repository.pendingChunks(limit: 1000);
  return result
      .map((chunks) => chunks.length)
      .getOrElse((failure) => throw FailureException(failure));
});
