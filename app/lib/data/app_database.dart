library;

import 'dart:typed_data';

import 'package:drift/drift.dart';

import 'tables.dart';
import 'vector_codec.dart';

part 'app_database.g.dart';

class KeywordHit {
  const KeywordHit({
    required this.chunkId,
    required this.noteId,
    required this.text,
    required this.start,
    required this.end,
    required this.score,
  });

  final String chunkId;

  final String noteId;

  final String text;

  final int start;

  final int end;

  final double score;
}

class EmbeddedChunk {
  const EmbeddedChunk({
    required this.chunkId,
    required this.noteId,
    required this.text,
    required this.start,
    required this.end,
    required this.vector,
    required this.providerId,
  });

  final String chunkId;

  final String noteId;

  final String text;

  final int start;

  final int end;

  final Float32List vector;

  final String providerId;
}

class PendingChunk {
  const PendingChunk({
    required this.chunkId,
    required this.noteId,
    required this.text,
    required this.contentHash,
    required this.start,
    required this.end,
  });

  final String chunkId;

  final String noteId;

  final String text;

  final String contentHash;

  final int start;

  final int end;
}

@DriftDatabase(tables: [Notes, Chunks, EmbeddingCache], include: {'fts.drift'})
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);
  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
  );

  Future<List<NoteRow>> allNotes() {
    return (select(
      notes,
    )..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])).get();
  }

  Future<NoteRow?> noteById(String id) {
    return (select(notes)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<ChunkRow>> saveNoteWithChunks(
    NotesCompanion note,
    List<ChunksCompanion> newChunks,
  ) async {
    return transaction(() async {
      await into(notes).insertOnConflictUpdate(note);

      final noteId = note.id.value;
      await (delete(chunks)..where((t) => t.noteId.equals(noteId))).go();
      await (delete(chunkFts)..where((t) => t.noteId.equals(noteId))).go();

      for (final chunk in newChunks) {
        final rowId = await into(chunks).insert(chunk);
        await into(chunkFts).insert(
          ChunkFtsCompanion.insert(
            content: chunk.content.value,
            noteId: chunk.noteId.value,
            rowid: Value(rowId),
          ),
        );
      }

      return (select(chunks)
            ..where((t) => t.noteId.equals(noteId))
            ..orderBy([(t) => OrderingTerm.asc(t.chunkIndex)]))
          .get();
    });
  }

  Future<void> deleteNoteCascade(String id) async {
    await transaction(() async {
      await (delete(chunks)..where((t) => t.noteId.equals(id))).go();
      await (delete(chunkFts)..where((t) => t.noteId.equals(id))).go();
      await (delete(notes)..where((t) => t.id.equals(id))).go();
    });
  }

  Future<ChunkRow?> chunkById(String id) {
    return (select(chunks)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<KeywordHit>> searchKeyword(String ftsQuery, int limit) {
    return customSelect(
          '''
      SELECT c.id     AS chunk_id,
             c.note_id AS note_id,
             c.content AS text,
             c.start_offset AS start_offset,
             c.end_offset   AS end_offset,
             bm25(chunk_fts) AS score
      FROM chunk_fts
      JOIN chunks c ON c.rowid = chunk_fts.rowid
      WHERE chunk_fts MATCH ?1
      ORDER BY score
      LIMIT ?2
      ''',
          variables: [Variable.withString(ftsQuery), Variable.withInt(limit)],
          readsFrom: {chunks, chunkFts},
        )
        .map(
          (row) => KeywordHit(
            chunkId: row.read<String>('chunk_id'),
            noteId: row.read<String>('note_id'),
            text: row.read<String>('text'),
            start: row.read<int>('start_offset'),
            end: row.read<int>('end_offset'),
            score: row.read<double>('score'),
          ),
        )
        .get();
  }

  Future<List<KeywordHit>> searchKeywordLike(String term, int limit) {
    return customSelect(
          '''
      SELECT c.id     AS chunk_id,
             c.note_id AS note_id,
             c.content AS text,
             c.start_offset AS start_offset,
             c.end_offset   AS end_offset
      FROM chunks c
      WHERE c.content LIKE ?1
      LIMIT ?2
      ''',
          variables: [Variable.withString('%$term%'), Variable.withInt(limit)],
          readsFrom: {chunks},
        )
        .map(
          (row) => KeywordHit(
            chunkId: row.read<String>('chunk_id'),
            noteId: row.read<String>('note_id'),
            text: row.read<String>('text'),
            start: row.read<int>('start_offset'),
            end: row.read<int>('end_offset'),

            score: 0,
          ),
        )
        .get();
  }

  Future<List<EmbeddedChunk>> embeddedChunksFor(String providerId) async {
    final rows = await (select(chunks).join([
      innerJoin(
        embeddingCache,
        embeddingCache.contentHash.equalsExp(chunks.contentHash) &
            embeddingCache.providerId.equals(providerId),
      ),
    ])..where(embeddingCache.providerId.equals(providerId))).get();

    final result = <EmbeddedChunk>[];
    for (final row in rows) {
      final vector = decodeVector(row.readTable(embeddingCache).vector);
      if (vector == null) continue;
      result.add(
        EmbeddedChunk(
          chunkId: row.readTable(chunks).id,
          noteId: row.readTable(chunks).noteId,
          text: row.readTable(chunks).content,
          start: row.readTable(chunks).startOffset,
          end: row.readTable(chunks).endOffset,
          vector: vector,
          providerId: providerId,
        ),
      );
    }
    return result;
  }

  Future<List<PendingChunk>> chunksWithoutEmbedding(
    String providerId,
    int limit,
  ) {
    return customSelect(
      '''
      SELECT c.id AS chunk_id,
             c.note_id AS note_id,
             c.content AS text,
             c.content_hash AS content_hash,
             c.start_offset AS start_offset,
             c.end_offset AS end_offset
      FROM chunks c
      LEFT JOIN embedding_cache e
        ON e.content_hash = c.content_hash AND e.provider_id = ?1
      WHERE e.content_hash IS NULL
      ORDER BY c.rowid
      LIMIT ?2
      ''',
      variables: [Variable.withString(providerId), Variable.withInt(limit)],
      readsFrom: {chunks, embeddingCache},
    ).map(_readPending).get();
  }

  Future<List<PendingChunk>> chunksWithoutEmbeddingAmong(
    Iterable<String> chunkIds,
    String providerId,
  ) {
    final ids = chunkIds.toList(growable: false);
    if (ids.isEmpty) return Future.value(const <PendingChunk>[]);
    final placeholders = List.filled(ids.length, '?').join(', ');
    return customSelect(
      '''
      SELECT c.id AS chunk_id,
             c.note_id AS note_id,
             c.content AS text,
             c.content_hash AS content_hash,
             c.start_offset AS start_offset,
             c.end_offset AS end_offset
      FROM chunks c
      LEFT JOIN embedding_cache e
        ON e.content_hash = c.content_hash AND e.provider_id = ?
      WHERE c.id IN ($placeholders)
        AND e.content_hash IS NULL
      ''',
      variables: [
        Variable.withString(providerId),
        ...ids.map(Variable.withString),
      ],
      readsFrom: {chunks, embeddingCache},
    ).map(_readPending).get();
  }

  PendingChunk _readPending(QueryRow row) => PendingChunk(
    chunkId: row.read<String>('chunk_id'),
    noteId: row.read<String>('note_id'),
    text: row.read<String>('text'),
    contentHash: row.read<String>('content_hash'),
    start: row.read<int>('start_offset'),
    end: row.read<int>('end_offset'),
  );

  Future<List<ChunkRow>> chunkRowsByIds(Iterable<String> ids) {
    final list = ids.toList(growable: false);
    if (list.isEmpty) return Future.value(const <ChunkRow>[]);
    return (select(chunks)..where((t) => t.id.isIn(list))).get();
  }

  Future<Float32List?> embeddingFor(
    String contentHash,
    String providerId,
  ) async {
    final row =
        await (select(embeddingCache)..where(
              (t) =>
                  t.contentHash.equals(contentHash) &
                  t.providerId.equals(providerId),
            ))
            .getSingleOrNull();
    if (row == null) return null;
    return decodeVector(row.vector);
  }

  Future<int> pendingEmbeddingCount(String providerId) async {
    final row = await customSelect(
      '''
      SELECT COUNT(*) AS n
      FROM chunks c
      LEFT JOIN embedding_cache e
        ON e.content_hash = c.content_hash AND e.provider_id = ?1
      WHERE e.content_hash IS NULL
      ''',
      variables: [Variable.withString(providerId)],
      readsFrom: {chunks, embeddingCache},
    ).getSingle();
    return row.read<int>('n');
  }

  Future<void> putEmbeddings(List<EmbeddingCacheCompanion> entries) async {
    if (entries.isEmpty) return;
    await batch((b) {
      b.insertAllOnConflictUpdate(embeddingCache, entries);
    });
  }

  Future<int> pruneOrphanEmbeddings() async {
    return customUpdate(
      '''
      DELETE FROM embedding_cache
      WHERE NOT EXISTS (
        SELECT 1 FROM chunks c WHERE c.content_hash = embedding_cache.content_hash
      )
      ''',
      updates: {embeddingCache},
    );
  }

  Future<int> staleEmbeddingCount(String providerId) async {
    final row = await customSelect(
      '''
      SELECT COUNT(*) AS n
      FROM embedding_cache
      WHERE provider_id <> ?1
      ''',
      variables: [Variable.withString(providerId)],
      readsFrom: {embeddingCache},
    ).getSingle();
    return row.read<int>('n');
  }

  Future<int> anyEmbeddingCount() async {
    final row = await customSelect(
      'SELECT COUNT(*) AS n FROM embedding_cache',
      readsFrom: {embeddingCache},
    ).getSingle();
    return row.read<int>('n');
  }

  Future<int?> storedDimensions() async {
    final row = await customSelect(
      'SELECT dimensions FROM embedding_cache LIMIT 1',
      readsFrom: {embeddingCache},
    ).getSingleOrNull();
    return row?.read<int>('dimensions');
  }
}
