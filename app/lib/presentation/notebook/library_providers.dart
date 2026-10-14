library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities.dart';
import '../../domain/library.dart';
import '../../injection.dart';
import 'notes_providers.dart';

class SearchScopeNotifier extends Notifier<SearchScope> {
  @override
  SearchScope build() => SearchScope.all;

  void set(SearchScope scope) => state = scope;

  void clear() => state = SearchScope.all;
}

final searchScopeProvider = NotifierProvider<SearchScopeNotifier, SearchScope>(
  SearchScopeNotifier.new,
);

final effectiveScopeProvider = Provider<SearchScope>((ref) {
  final scope = ref.watch(searchScopeProvider);
  switch (scope) {
    case NotesScope():
      return scope;
    case NotebookScope(:final notebookId):
      final notebooks = ref.watch(notebooksProvider).value;
      if (notebooks == null) return scope;
      return notebooks.any((notebook) => notebook.id == notebookId)
          ? scope
          : SearchScope.all;
    case TagScope(:final tagName):
      final tags = ref.watch(allTagsProvider).value;
      if (tags == null) return scope;
      return tags.any((tag) => tag.name == tagName) ? scope : SearchScope.all;
  }
});

final notebooksProvider = FutureProvider<List<Notebook>>((ref) async {
  ref.watch(libraryRevisionProvider);
  final result = await ref.watch(noteRepositoryProvider).listNotebooks();
  return result.getOrElse((failure) => throw failure.userMessage);
});

final allTagsProvider = FutureProvider<List<Tag>>((ref) async {
  ref.watch(libraryRevisionProvider);
  final result = await ref.watch(noteRepositoryProvider).listTags();
  return result.getOrElse((failure) => throw failure.userMessage);
});

final tagsOnNoteProvider = FutureProvider.family<List<Tag>, String>((
  ref,
  noteId,
) async {
  ref.watch(libraryRevisionProvider);
  final result = await ref.watch(noteRepositoryProvider).tagsOn(noteId);
  return result.getOrElse((failure) => throw failure.userMessage);
});

final notebookOfNoteProvider = Provider.family<String?, String>((ref, noteId) {
  final notes = ref.watch(notesProvider).value ?? const <Note>[];
  for (final note in notes) {
    if (note.id == noteId) return note.notebookId;
  }
  return null;
});

class LibraryActions {
  LibraryActions(this._ref);

  final Ref _ref;

  Future<String?> addNotebook(String name) async {
    final result = await _ref
        .read(noteRepositoryProvider)
        .saveNotebook(name: name);
    final id = result.valueOrNull;
    if (id != null) _ref.read(libraryRevisionProvider.notifier).bump();
    return id;
  }

  Future<int> removeNotebook(String id) async {
    final result = await _ref.read(noteRepositoryProvider).deleteNotebook(id);
    final moved = result.valueOrNull ?? 0;
    _ref.read(libraryRevisionProvider.notifier).bump();

    await _ref.read(notesProvider.notifier).reload();
    await _ref.read(searchProvider.notifier).rerun();
    return moved;
  }

  Future<void> setTags(String noteId, Iterable<String> names) async {
    await _ref.read(noteRepositoryProvider).setTagsOn(noteId, names);
    await _afterMetadataChange();
  }

  Future<void> setNotebook(String noteId, String? notebookId) async {
    await _ref.read(noteRepositoryProvider).setNotebookOn(noteId, notebookId);
    await _afterMetadataChange();
  }

  Future<void> _afterMetadataChange() async {
    _ref.read(libraryRevisionProvider.notifier).bump();

    try {
      await _ref.read(searchProvider.notifier).rerun();
    } on Object {}
  }
}

final libraryActionsProvider = Provider<LibraryActions>(LibraryActions.new);
