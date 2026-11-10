library;

import 'package:flutter/foundation.dart';

import '../../app/destinations.dart';
import '../../design/design.dart';
import '../../domain/entities.dart';
import 'ask_providers.dart';
import '../match_label.dart';

@immutable
class AskSource {
  const AskSource({required this.passage, this.note, this.citation});

  final RetrievedPassage passage;

  final Note? note;

  final Citation? citation;

  int? get marker => citation?.marker;

  bool get isCited => citation != null;

  String get noteTitle => note?.displayTitle ?? 'Note unavailable';

  String get excerpt => passage.text;

  String? get metadata {
    final note = this.note;
    if (note == null) return null;
    return 'Saved ${savedLabel(note.updatedAt)}';
  }

  String get matchLabel => matchLabelFor(passage);

  String get location =>
      '${NoteDestination(id: passage.noteId).location}'
      '?start=${passage.start}&end=${passage.end}';

  AnswerSource toAnswerSource({VoidCallback? onTap}) => AnswerSource(
    marker: marker,
    title: noteTitle,
    sourceId: passage.noteId,
    paper: note?.paper,
    excerpt: excerpt,
    metadata: metadata,
    subtitle: matchLabel,
    onTap: onTap,
  );
}

List<AskSource> citedSources(AskState state, List<Note>? notes) {
  final notesById = <String, Note>{
    for (final note in notes ?? const <Note>[]) note.id: note,
  };
  final passagesById = <String, RetrievedPassage>{
    for (final passage in state.sources) passage.chunkId: passage,
  };
  final seen = <String>{};
  final result = <AskSource>[];

  for (final citation in state.citations) {
    if (!seen.add(citation.chunkId)) continue;
    final passage = passagesById[citation.chunkId];

    if (passage == null) continue;
    result.add(
      AskSource(
        passage: passage,
        note: notesById[passage.noteId],
        citation: citation,
      ),
    );
  }
  return result;
}

List<AskSource> uncitedSources(AskState state, List<Note>? notes) {
  final notesById = <String, Note>{
    for (final note in notes ?? const <Note>[]) note.id: note,
  };
  final citedChunks = <String>{
    for (final citation in state.citations) citation.chunkId,
  };
  final seen = <String>{};
  final result = <AskSource>[];

  for (final passage in state.sources) {
    if (citedChunks.contains(passage.chunkId)) continue;
    if (!seen.add(passage.chunkId)) continue;
    result.add(AskSource(passage: passage, note: notesById[passage.noteId]));
  }
  return result;
}

int otherRetrievedNoteCount(List<AskSource> cited, List<AskSource> other) {
  final citedNoteIds = <String>{
    for (final source in cited) source.passage.noteId,
  };
  return <String>{
    for (final source in other)
      if (!citedNoteIds.contains(source.passage.noteId)) source.passage.noteId,
  }.length;
}

String savedLabel(DateTime date) => '${_months[date.month - 1]} ${date.day}';

const List<String> _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
