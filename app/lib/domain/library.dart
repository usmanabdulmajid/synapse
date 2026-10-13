library;

class Notebook {
  const Notebook({required this.id, required this.name, this.noteCount = 0});

  final String id;

  final String name;

  final int noteCount;

  @override
  bool operator ==(Object other) =>
      other is Notebook &&
      other.id == id &&
      other.name == name &&
      other.noteCount == noteCount;

  @override
  int get hashCode => Object.hash(id, name, noteCount);

  @override
  String toString() => 'Notebook($id, "$name", $noteCount notes)';
}

class Tag {
  const Tag({required this.id, required this.name});

  final String id;

  final String name;

  @override
  bool operator ==(Object other) =>
      other is Tag && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);

  @override
  String toString() => 'Tag($name)';
}

sealed class SearchScope {
  const SearchScope();

  static const SearchScope all = NotesScope();

  static SearchScope notebook(String notebookId) =>
      NotebookScope(notebookId: notebookId);

  static SearchScope tag(String tagName) => TagScope(tagName);

  bool get isNarrowed => this is! NotesScope;

  String get label => switch (this) {
    NotesScope() => 'All notes',
    final NotebookScope _ => 'Notebook',
    final TagScope scope => '#${scope.tagName}',
  };

  @override
  String toString() => '$runtimeType($label)';
}

final class NotesScope extends SearchScope {
  const NotesScope();
}

final class NotebookScope extends SearchScope {
  const NotebookScope({required this.notebookId});

  final String notebookId;

  @override
  String get label => 'Notebook';

  @override
  bool operator ==(Object other) =>
      other is NotebookScope && other.notebookId == notebookId;

  @override
  int get hashCode => notebookId.hashCode;
}

final class TagScope extends SearchScope {
  TagScope(String tagName) : tagName = tagName.trim().toLowerCase();

  final String tagName;

  @override
  bool operator ==(Object other) =>
      other is TagScope && other.tagName == tagName;

  @override
  int get hashCode => tagName.hashCode;
}
