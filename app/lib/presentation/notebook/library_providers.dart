library;

import '../../core/failure_exception.dart';
import '../../core/result.dart';
import '../../domain/library.dart';
import '../../injection.dart';
import 'notes_providers.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    case TagScope(:final tagName):
      final tags = ref.watch(allTagsProvider).value;
      if (tags == null) return scope;
      return tags.any((tag) => tag.name == tagName) ? scope : SearchScope.all;
  }
});

final allTagsProvider = FutureProvider<List<Tag>>((ref) async {
  ref.watch(libraryRevisionProvider);
  final result = await ref.watch(noteRepositoryProvider).listTags();
  return result.getOrElse((failure) => throw FailureException(failure));
});

final tagsOnNoteProvider = FutureProvider.family<List<Tag>, String>((
  ref,
  noteId,
) async {
  ref.watch(libraryRevisionProvider);
  final result = await ref.watch(noteRepositoryProvider).tagsOn(noteId);
  return result.getOrElse((failure) => throw FailureException(failure));
});

class LibraryActions {
  LibraryActions(this._ref);

  final Ref _ref;

  Future<Result<void>> setTags(String noteId, Iterable<String> names) async {
    final result = await _ref
        .read(noteRepositoryProvider)
        .setTagsOn(noteId, names);
    await _afterMetadataChange();
    return result;
  }

  Future<void> _afterMetadataChange() async {
    _ref.read(libraryRevisionProvider.notifier).bump();

    try {
      await _ref.read(searchProvider.notifier).rerun();
    } on Object {
      // The library change still stands when a search refresh fails.
    }
  }
}

final libraryActionsProvider = Provider<LibraryActions>(LibraryActions.new);
