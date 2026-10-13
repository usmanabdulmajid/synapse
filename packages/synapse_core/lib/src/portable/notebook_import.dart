library;

import 'notebook_export.dart';

enum ImportNoteStatus { added, unchanged, conflict }

class PlannedImportNote {
  const PlannedImportNote({required this.note, required this.status});

  final PortableNote note;

  final ImportNoteStatus status;

  @override
  String toString() => 'PlannedImportNote(${note.id}, ${status.name})';
}

enum ConflictChoice { keepLocal, replaceLocal }

class NotebookImportPlan {
  const NotebookImportPlan({
    required this.notes,
    this.notebooks = const <PortableNotebook>[],
    this.missing = const <MissingExportField>[],
  });

  final List<PlannedImportNote> notes;

  final List<PortableNotebook> notebooks;

  final List<MissingExportField> missing;

  int get added =>
      notes.where((planned) => planned.status == ImportNoteStatus.added).length;

  int get unchanged => notes
      .where((planned) => planned.status == ImportNoteStatus.unchanged)
      .length;

  int get conflicts => notes
      .where((planned) => planned.status == ImportNoteStatus.conflict)
      .length;

  int get imagesNotIncluded =>
      notes.fold(0, (total, planned) => total + planned.note.images.length);

  List<PortableNote> resolve(Map<String, ConflictChoice> decisions) => [
    for (final planned in notes)
      if (planned.status == ImportNoteStatus.added)
        planned.note
      else if (planned.status == ImportNoteStatus.conflict &&
          decisions[planned.note.id] == ConflictChoice.replaceLocal)
        planned.note,
  ];

  List<PortableNote> unresolvedConflicts(
    Map<String, ConflictChoice> decisions,
  ) => [
    for (final planned in notes)
      if (planned.status == ImportNoteStatus.conflict &&
          decisions[planned.note.id] != ConflictChoice.replaceLocal)
        planned.note,
  ];

  @override
  String toString() =>
      'NotebookImportPlan($added added, $unchanged unchanged, '
      '$conflicts conflicting)';
}

NotebookImportPlan planNotebookImport({
  required NotebookExport from,
  Iterable<PortableNote> into = const <PortableNote>[],
  Iterable<MissingExportField> missing = const <MissingExportField>[],
}) {
  final local = <String, PortableNote>{for (final note in into) note.id: note};

  return NotebookImportPlan(
    notes: [
      for (final incoming in from.notes)
        PlannedImportNote(
          note: incoming,
          status: switch (local[incoming.id]) {
            null => ImportNoteStatus.added,
            final existing when _isSameNote(existing, incoming) =>
              ImportNoteStatus.unchanged,
            _ => ImportNoteStatus.conflict,
          },
        ),
    ],
    notebooks: from.notebooks,
    missing: missing.toList(growable: false),
  );
}

bool _isSameNote(PortableNote local, PortableNote incoming) {
  if (local.title != incoming.title) return false;
  if (local.body != incoming.body) return false;
  if (local.notebookId != incoming.notebookId) return false;
  return _folded(local.tags).difference(_folded(incoming.tags)).isEmpty &&
      _folded(incoming.tags).difference(_folded(local.tags)).isEmpty;
}

Set<String> _folded(Iterable<String> names) => {
  for (final name in names)
    if (name.trim().isNotEmpty) name.trim().toLowerCase(),
};
