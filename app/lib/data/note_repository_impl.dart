library;

import 'dart:typed_data';

import 'package:drift/drift.dart';
import 'package:synapse_core/synapse_core.dart';

import '../core/result.dart';
import '../domain/entities.dart';
import '../domain/repositories.dart';
import 'app_database.dart';
import 'content_hash.dart';
import 'fts_query.dart';
import 'vector_codec.dart';

class DriftNoteRepository implements NoteRepository {
  DriftNoteRepository({
    required this.database,
    required this.embeddingProviderId,
    this.chunker = const TextChunker(),
  });

  final AppDatabase database;

  final String embeddingProviderId;

  final TextChunker chunker;

  @override
  Future<Result<List<Note>>> listNotes() => guardAsync(() async {
    final rows = await database.allNotes();
    return rows.map(_toNote).toList(growable: false);
  });

  @override
  Future<Result<Note>> getNote(String id) => guardAsync(() async {
    final row = await database.noteById(id);
    if (row == null) {
      throw StateError('No note with id "$id".');
    }
    return _toNote(row);
  });

  @override
  Future<Result<Note>> saveNote(Note note) => guardAsync(() async {
    final spans = note.isBlank ? const <TextChunk>[] : chunker.chunk(note.body);

    final companions = <ChunksCompanion>[];
    for (final span in spans) {
      companions.add(
        ChunksCompanion.insert(
          id: Chunk.chunkId(note.id, span.index),
          noteId: note.id,
          chunkIndex: span.index,
          content: span.text,
          startOffset: span.start,
          endOffset: span.end,
          contentHash: contentHash(span.text),
        ),
      );
    }

    final revision = note.createdAt == null ? 1 : 2;

    await database.saveNoteWithChunks(
      NotesCompanion.insert(
        id: note.id,
        title: Value(note.title),
        body: note.body,
        updatedAt: note.updatedAt.millisecondsSinceEpoch,
        createdAt:
            note.createdAt?.millisecondsSinceEpoch ??
            note.updatedAt.millisecondsSinceEpoch,
        revision: Value(revision),
      ),
      companions,
    );

    return Note(
      id: note.id,
      title: note.title,
      body: note.body,
      updatedAt: note.updatedAt,
      createdAt: note.createdAt,
    );
  });

  @override
  Future<Result<void>> deleteNote(String id) => guardAsync(() async {
    await database.deleteNoteCascade(id);

    await database.pruneOrphanEmbeddings();
  });

  @override
  Future<Result<List<RetrievedPassage>>> searchKeyword(
    String query, {
    int limit = 20,
  }) => guardAsync(() async {
    final sanitized = FtsQuery.sanitize(query);
    if (sanitized == null) {
      final term = FtsQuery.fallbackTerm(query);
      if (term == null) return const <RetrievedPassage>[];
      final fallback = await database.searchKeywordLike(term, limit);
      return _toPassages(fallback, isKeyword: true);
    }

    final hits = await database.searchKeyword(sanitized, limit);
    return _toPassages(hits, isKeyword: true);
  });

  @override
  Future<Result<List<Chunk>>> pendingChunks({int limit = 64}) =>
      guardAsync(() async {
        final pending = await database.chunksWithoutEmbedding(
          embeddingProviderId,
          limit,
        );
        return pending
            .map(
              (p) => Chunk(
                id: p.chunkId,
                noteId: p.noteId,
                index: _indexFromChunkId(p.chunkId),
                text: p.text,
                start: p.start,
                end: p.end,
                contentHash: p.contentHash,
              ),
            )
            .toList(growable: false);
      });

  @override
  Future<Result<void>> storeEmbeddings(Map<String, Float32List> byChunkId) =>
      guardAsync(() async {
        if (byChunkId.isEmpty) return;
        final rows = await database.chunkRowsByIds(byChunkId.keys);
        final now = DateTime.now().millisecondsSinceEpoch;
        final entries = <EmbeddingCacheCompanion>[];
        for (final row in rows) {
          final vector = byChunkId[row.id];
          if (vector == null || vector.isEmpty) continue;
          entries.add(
            EmbeddingCacheCompanion.insert(
              contentHash: row.contentHash,
              providerId: embeddingProviderId,
              dimensions: vector.length,
              vector: encodeVector(vector),
              createdAt: now,
            ),
          );
        }
        await database.putEmbeddings(entries);
      });

  @override
  Future<Result<List<Chunk>>> embeddedChunks() => guardAsync(() async {
    final embedded = await database.embeddedChunksFor(embeddingProviderId);
    return embedded
        .map(
          (e) => Chunk(
            id: e.chunkId,
            noteId: e.noteId,
            index: _indexFromChunkId(e.chunkId),
            text: e.text,
            start: e.start,
            end: e.end,
            contentHash: cacheKey(e.text),
            embedding: e.vector,
          ),
        )
        .toList(growable: false);
  });

  @override
  Future<Result<int>> markStaleEmbeddings(String currentProviderId) =>
      guardAsync(() async {
        final anyRows = await database.anyEmbeddingCount();
        if (anyRows == 0) return 0;
        return database.staleEmbeddingCount(currentProviderId);
      });

  @override
  Future<Result<Chunk>> getChunk(String chunkId) => guardAsync(() async {
    final row = await database.chunkById(chunkId);
    if (row == null) {
      throw StateError('No chunk with id "$chunkId".');
    }
    final embedding = await database.embeddingFor(
      row.contentHash,
      embeddingProviderId,
    );
    return _toChunk(row, embedding: embedding);
  });

  Note _toNote(NoteRow row) => Note(
    id: row.id,
    title: row.title,
    body: row.body,
    updatedAt: DateTime.fromMillisecondsSinceEpoch(row.updatedAt),
    createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt),
  );

  Chunk _toChunk(ChunkRow row, {Float32List? embedding}) => Chunk(
    id: row.id,
    noteId: row.noteId,
    index: row.chunkIndex,
    text: row.content,
    start: row.startOffset,
    end: row.endOffset,
    contentHash: row.contentHash,
    embedding: embedding,
  );

  List<RetrievedPassage> _toPassages(
    List<KeywordHit> hits, {
    required bool isKeyword,
  }) {
    final passages = <RetrievedPassage>[];
    for (var i = 0; i < hits.length; i++) {
      final hit = hits[i];
      passages.add(
        RetrievedPassage(
          chunkId: hit.chunkId,
          noteId: hit.noteId,
          text: hit.text,
          start: hit.start,
          end: hit.end,

          score: -hit.score,
          keywordRank: isKeyword ? i + 1 : null,
        ),
      );
    }
    return passages;
  }

  int _indexFromChunkId(String chunkId) {
    final separator = chunkId.lastIndexOf('#');
    if (separator < 0) return 0;
    return int.tryParse(chunkId.substring(separator + 1)) ?? 0;
  }
}
