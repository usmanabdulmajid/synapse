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
    if (destination == defaultDestination) return const LeaveApp();
    return const GoBack(defaultDestination);
  }
}
