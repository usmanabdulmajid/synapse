library;

import 'package:intl/intl.dart';

import '../../app/destinations.dart';
import '../../design/design.dart';
import '../../domain/entities.dart';
import '../../l10n/l10n.dart';
import 'ask_providers.dart';
import '../match_label.dart';

import 'package:flutter/foundation.dart';

@immutable
class AskSource {
  const AskSource({required this.passage, this.note, this.citation});

  final RetrievedPassage passage;

  final Note? note;

  final Citation? citation;

  int? get marker => citation?.marker;

  bool get isCited => citation != null;

  String noteTitle(AppLocalizations l10n) =>
      note?.displayTitle ?? l10n.askNoteUnavailable;

  String get excerpt => passage.text;

  String? metadataIn(AppLocalizations l10n) {
    final note = this.note;
    if (note == null) return null;
    return l10n.askSavedDate(savedLabel(l10n, note.updatedAt));
  }

  String matchLabelIn(AppLocalizations l10n) => matchLabelFor(l10n, passage);

  String get location {
    final attachment = passage.attachmentId;
    return '${NoteDestination(id: passage.noteId).location}'
        '?start=${passage.start}&end=${passage.end}'
        '${attachment == null ? '' : '&attachment=${Uri.encodeQueryComponent(attachment)}'}';
  }

  AnswerSource toAnswerSource(AppLocalizations l10n, {VoidCallback? onTap}) =>
      AnswerSource(
        marker: marker,
        title: noteTitle(l10n),
        sourceId: passage.noteId,
        paper: note?.paper,
        excerpt: excerpt,
        metadata: metadataIn(l10n),
        subtitle: matchLabelIn(l10n),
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

String savedLabel(AppLocalizations l10n, DateTime date) =>
    DateFormat.MMMMd(l10n.localeName).format(date);
