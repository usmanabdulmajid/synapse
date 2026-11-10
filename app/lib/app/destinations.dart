library;

sealed class Destination {
  const Destination();

  String get location;

  String get displayTitle;
}

class NotesListDestination extends Destination {
  const NotesListDestination();

  @override
  String get location => '/notes';

  @override
  String get displayTitle => 'Notes';

  @override
  bool operator ==(Object other) => other is NotesListDestination;

  @override
  int get hashCode => (NotesListDestination).hashCode;

  @override
  String toString() => 'NotesListDestination()';
}

class NoteDestination extends Destination {
  const NoteDestination({required this.id});

  final String id;

  @override
  String get location => '/notes/${Uri.encodeComponent(id)}';

  @override
  String get displayTitle => 'Note';

  @override
  bool operator ==(Object other) => other is NoteDestination && other.id == id;

  @override
  int get hashCode => Object.hash(NoteDestination, id);

  @override
  String toString() => 'NoteDestination($id)';
}

class RelatedNotesDestination extends Destination {
  const RelatedNotesDestination({required this.noteId});

  final String noteId;

  @override
  String get location => '/notes/${Uri.encodeComponent(noteId)}/related';

  @override
  String get displayTitle => 'Related notes';

  @override
  bool operator ==(Object other) =>
      other is RelatedNotesDestination && other.noteId == noteId;

  @override
  int get hashCode => Object.hash(RelatedNotesDestination, noteId);

  @override
  String toString() => 'RelatedNotesDestination($noteId)';
}

class NewNoteDestination extends Destination {
  const NewNoteDestination();

  static const String segment = 'new';

  @override
  String get location => '/notes/$segment';

  @override
  String get displayTitle => 'New note';

  @override
  bool operator ==(Object other) => other is NewNoteDestination;

  @override
  int get hashCode => (NewNoteDestination).hashCode;

  @override
  String toString() => 'NewNoteDestination()';
}

class AskDestination extends Destination {
  const AskDestination();

  @override
  String get location => '/ask';

  @override
  String get displayTitle => 'Ask';

  @override
  bool operator ==(Object other) => other is AskDestination;

  @override
  int get hashCode => (AskDestination).hashCode;

  @override
  String toString() => 'AskDestination()';
}

class OtherRetrievedNotesDestination extends Destination {
  const OtherRetrievedNotesDestination();

  @override
  String get location => '/ask/other';

  @override
  String get displayTitle => 'Other Retrieved Notes';

  @override
  bool operator ==(Object other) => other is OtherRetrievedNotesDestination;

  @override
  int get hashCode => (OtherRetrievedNotesDestination).hashCode;

  @override
  String toString() => 'OtherRetrievedNotesDestination()';
}

class SettingsDestination extends Destination {
  const SettingsDestination();

  @override
  String get location => '/settings';

  @override
  String get displayTitle => 'Settings';

  @override
  bool operator ==(Object other) => other is SettingsDestination;

  @override
  int get hashCode => (SettingsDestination).hashCode;

  @override
  String toString() => 'SettingsDestination()';
}

sealed class SettingsPageDestination extends Destination {
  const SettingsPageDestination();

  @override
  bool operator ==(Object other) => other.runtimeType == runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() => '$runtimeType()';
}

class AnswerGenerationDestination extends SettingsPageDestination {
  const AnswerGenerationDestination();

  @override
  String get location => '/settings/answer';

  @override
  String get displayTitle => 'Answer generation';
}

class SearchIndexingDestination extends SettingsPageDestination {
  const SearchIndexingDestination();

  @override
  String get location => '/settings/indexing';

  @override
  String get displayTitle => 'Search & indexing';
}

class NotebookDataDestination extends SettingsPageDestination {
  const NotebookDataDestination();

  @override
  String get location => '/settings/data';

  @override
  String get displayTitle => 'Notebook & data';
}

class PrivacyStorageDestination extends SettingsPageDestination {
  const PrivacyStorageDestination();

  @override
  String get location => '/settings/privacy';

  @override
  String get displayTitle => 'Privacy & storage';
}

class HowItWorksDestination extends SettingsPageDestination {
  const HowItWorksDestination();

  @override
  String get location => '/settings/how-it-works';

  @override
  String get displayTitle => 'How Synapse works';
}

class AdvancedDemoDestination extends SettingsPageDestination {
  const AdvancedDemoDestination();

  @override
  String get location => '/settings/advanced';

  @override
  String get displayTitle => 'Advanced / Demo';
}

const Destination defaultDestination = NotesListDestination();

const String newNoteSegment = NewNoteDestination.segment;

const String defaultLocation = '/notes';

sealed class BackOutcome {
  const BackOutcome();
}

class PopBack extends BackOutcome {
  const PopBack();

  @override
  String toString() => 'PopBack()';
}

class GoBack extends BackOutcome {
  const GoBack(this.destination);

  final Destination destination;

  @override
  bool operator ==(Object other) =>
      other is GoBack && other.destination == destination;

  @override
  int get hashCode => Object.hash(GoBack, destination);

  @override
  String toString() => 'GoBack($destination)';
}

class LeaveApp extends BackOutcome {
  const LeaveApp();

  @override
  String toString() => 'LeaveApp()';
}

class RouteResolver {
  const RouteResolver();

  Destination resolve(String location) {
    final Uri uri;
    try {
      uri = Uri.parse(location);
    } on FormatException {
      return defaultDestination;
    }

    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    return switch (segments) {
      [] => defaultDestination,
      ['notes'] => const NotesListDestination(),
      ['notes', NewNoteDestination.segment] => const NewNoteDestination(),

      ['notes', final id, 'related'] => RelatedNotesDestination(noteId: id),
      ['notes', final id] => NoteDestination(id: id),
      ['ask', 'other'] => const OtherRetrievedNotesDestination(),
      ['ask'] => const AskDestination(),
      ['settings'] => const SettingsDestination(),
      ['settings', 'answer'] => const AnswerGenerationDestination(),
      ['settings', 'indexing'] => const SearchIndexingDestination(),
      ['settings', 'data'] => const NotebookDataDestination(),
      ['settings', 'privacy'] => const PrivacyStorageDestination(),
      ['settings', 'advanced'] => const AdvancedDemoDestination(),
      _ => defaultDestination,
    };
  }

  bool isKnown(String location) => resolve(location) != defaultDestination;

  BackOutcome back(String location, {required bool canPop}) {
    if (canPop) return const PopBack();
    final destination = resolve(location);

    if (destination is OtherRetrievedNotesDestination) {
      return const GoBack(AskDestination());
    }

    if (destination is RelatedNotesDestination) {
      return GoBack(NoteDestination(id: destination.noteId));
    }

    if (destination is SettingsPageDestination) {
      return const GoBack(SettingsDestination());
    }
    if (destination == defaultDestination) return const LeaveApp();
    return const GoBack(defaultDestination);
  }
}
