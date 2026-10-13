library;

import 'dart:typed_data';

import 'package:synapse_core/synapse_core.dart';

class Note {
  const Note({
    required this.id,
    required this.title,
    required this.body,
    required this.updatedAt,
    this.createdAt,
    this.notebookId,
  });

  final String id;

  final String title;

  final String body;

  final DateTime updatedAt;

  final DateTime? createdAt;

  final String? notebookId;

  String get displayTitle {
    if (title.trim().isNotEmpty) return title.trim();
    final firstLine = body
        .split('\n')
        .map((line) => line.trim())
        .firstWhere((line) => line.isNotEmpty, orElse: () => '');
    if (firstLine.isEmpty) return 'Untitled note';
    return firstLine.length <= 60
        ? firstLine
        : '${firstLine.substring(0, 60)}…';
  }

  String get preview {
    final collapsed = body.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (collapsed.isEmpty) return 'No content yet';
    return collapsed.length <= 120
        ? collapsed
        : '${collapsed.substring(0, 120)}…';
  }

  bool get isBlank => body.trim().isEmpty;

  @override
  bool operator ==(Object other) =>
      other is Note &&
      other.id == id &&
      other.title == title &&
      other.body == body &&
      other.updatedAt == updatedAt &&
      other.createdAt == createdAt &&
      other.notebookId == notebookId;

  @override
  int get hashCode =>
      Object.hash(id, title, body, updatedAt, createdAt, notebookId);

  @override
  String toString() => 'Note($id, "$displayTitle")';
}

class Chunk {
  const Chunk({
    required this.id,
    required this.noteId,
    required this.index,
    required this.text,
    required this.start,
    required this.end,
    required this.contentHash,
    this.embedding,
  });

  final String id;

  final String noteId;

  final int index;

  final String text;

  final int start;

  final int end;

  final String contentHash;

  final Float32List? embedding;

  bool get isEmbedded => embedding != null && embedding!.isNotEmpty;

  factory Chunk.fromSpan({
    required String noteId,
    required TextChunk span,
    required String contentHash,
    Float32List? embedding,
  }) => Chunk(
    id: chunkId(noteId, span.index),
    noteId: noteId,
    index: span.index,
    text: span.text,
    start: span.start,
    end: span.end,
    contentHash: contentHash,
    embedding: embedding,
  );

  static String chunkId(String noteId, int index) => '$noteId#$index';

  @override
  String toString() => 'Chunk($id, ${text.length} chars)';
}

class Citation {
  const Citation({
    required this.marker,
    required this.chunkId,
    required this.noteId,
    required this.start,
    required this.end,
    this.attachmentId,
    this.snippet = '',
    this.noteTitle = '',
  });

  final int marker;

  final String chunkId;

  final String noteId;

  final int start;

  final int end;

  final String? attachmentId;

  final String snippet;

  final String noteTitle;

  @override
  bool operator ==(Object other) =>
      other is Citation &&
      other.marker == marker &&
      other.chunkId == chunkId &&
      other.noteId == noteId &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(marker, chunkId, noteId, start, end);

  @override
  String toString() => 'Citation([$marker] -> $noteId @$start)';
}

class RetrievedPassage {
  const RetrievedPassage({
    required this.chunkId,
    required this.noteId,
    required this.text,
    required this.start,
    required this.end,
    required this.score,
    this.attachmentId,
    this.vectorRank,
    this.keywordRank,
  });

  final String chunkId;

  final String noteId;

  final String text;

  final int start;

  final int end;

  final String? attachmentId;

  bool get isFromAttachment => attachmentId != null;

  final double score;

  final int? vectorRank;

  final int? keywordRank;

  String get matchReason {
    if (vectorRank != null && keywordRank != null) return 'keywords + meaning';
    if (keywordRank != null) return 'keywords';
    if (vectorRank != null) return 'meaning';
    return 'unknown';
  }

  List<QueryTermMark> marksForQuery(String query) =>
      markQueryTerms(passage: text, passageStart: start, query: query);

  @override
  String toString() => 'RetrievedPassage($chunkId, $score, $matchReason)';
}

class VectorHit {
  const VectorHit({
    required this.chunkId,
    required this.noteId,
    required this.text,
    required this.start,
    required this.end,
    required this.score,
    required this.rank,
    this.attachmentId,
  });

  final String chunkId;

  final String noteId;

  final String text;

  final int start;

  final int end;

  final String? attachmentId;

  final double score;

  final int rank;

  @override
  String toString() => 'VectorHit($chunkId, $score, rank $rank)';
}

class Answer {
  const Answer({
    required this.text,
    required this.citations,
    required this.isStreaming,
    this.rejectedMarkers = const <int>[],
  });

  final String text;

  final List<Citation> citations;

  final bool isStreaming;

  final List<int> rejectedMarkers;

  bool get isUncited => citations.isEmpty;

  bool get isFullyCited => rejectedMarkers.isEmpty && citations.isNotEmpty;

  @override
  String toString() =>
      'Answer(${text.length} chars, ${citations.length} citations)';
}
