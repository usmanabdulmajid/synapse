library;

import 'dart:typed_data';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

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
    this.attachmentId,
  });

  final String chunkId;

  final String noteId;

  final String text;

  final int start;

  final int end;

  final String? attachmentId;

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
    this.attachmentId,
  });

  final String chunkId;

  final String noteId;

  final String text;

  final int start;

  final int end;

  final String? attachmentId;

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

@DriftDatabase(
  tables: [Notes, Chunks, EmbeddingCache, Tags, NoteTags, Attachments],
  include: {'fts.drift'},
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await customStatement(
          'CREATE TABLE IF NOT EXISTS "notebooks" ("id" TEXT NOT NULL, '
          '"name" TEXT NOT NULL, "updated_at" INTEGER NOT NULL, '
          'PRIMARY KEY ("id"))',
        );
        await customStatement(
          'ALTER TABLE "notes" ADD COLUMN "notebook_id" TEXT NULL',
        );
        await m.createTable(tags);
        await m.createTable(noteTags);
      }
      if (from < 3) {
        await m.createTable(attachments);
      }
      if (from < 4) {
        await m.alterTable(TableMigration(_NotesAtV4(this)));

        await customStatement('DROP TABLE IF EXISTS "notebooks"');
      }
      if (from < 5) {
        await m.alterTable(TableMigration(attachments));
      }
      if (from < 6) {
        await customStatement(
          'ALTER TABLE "notes" ADD COLUMN "paper" TEXT NULL',
        );
      }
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

      final previous = await _chunkRowIdsWhere(
        'note_id = ? AND id NOT LIKE ?',
        [noteId, '%#%#%'],
      );
      if (previous.isNotEmpty) {
        final placeholders = List.filled(previous.length, '?').join(', ');
        await customUpdate(
          'DELETE FROM chunk_fts WHERE rowid IN ($placeholders)',
          variables: [for (final rowId in previous) Variable.withInt(rowId)],
          updates: {chunkFts},
        );
      }
      await (delete(chunks)..where(_bodyChunkOf(noteId))).go();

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

  Expression<bool> Function($ChunksTable) _bodyChunkOf(String noteId) =>
      (t) => t.noteId.equals(noteId) & t.id.like('%#%#%').not();

  static String chunkPrefix(String noteId) => '$noteId#';

  static String attachmentChunkId(
    String noteId,
    String attachmentId,
    int index,
  ) => '${chunkPrefix(noteId)}$attachmentId#$index';

  static String? attachmentIdOfChunk(String chunkId) {
    final parts = chunkId.split('#');
    if (parts.length < 3) return null;
    return parts[1];
  }

  static String attachmentChunkPrefix(String noteId, String attachmentId) =>
      '${chunkPrefix(noteId)}$attachmentId#';

  Future<bool> storeAttachmentChunksIfLive(
    String noteId,
    String attachmentId,
    List<ChunksCompanion> passages,
  ) async {
    final prefix = attachmentChunkPrefix(noteId, attachmentId);
    return transaction(() async {
      if (await attachmentById(attachmentId) == null) return false;

      final previous = await _chunkRowIdsWhere('id LIKE ?', ['$prefix%']);
      if (previous.isNotEmpty) {
        final placeholders = List.filled(previous.length, '?').join(', ');
        await customUpdate(
          'DELETE FROM chunk_fts WHERE rowid IN ($placeholders)',
          variables: [for (final rowId in previous) Variable.withInt(rowId)],
          updates: {chunkFts},
        );
      }
      await (delete(chunks)..where((t) => t.id.like('$prefix%'))).go();

      for (final passage in passages) {
        final rowId = await into(chunks).insert(passage);
        await into(chunkFts).insert(
          ChunkFtsCompanion.insert(
            content: passage.content.value,
            noteId: passage.noteId.value,
            rowid: Value(rowId),
          ),
        );
      }

      return true;
    });
  }

  Future<List<int>> _chunkRowIdsWhere(
    String predicate,
    List<String> arguments,
  ) async {
    final rows = await customSelect(
      'SELECT rowid AS row_id FROM chunks WHERE $predicate',
      variables: [
        for (final argument in arguments) Variable.withString(argument),
      ],
      readsFrom: {chunks},
    ).get();
    return [for (final row in rows) row.read<int>('row_id')];
  }

  Future<int> attachmentChunkCount(String attachmentId) async {
    final row = await customSelect(
      'SELECT COUNT(*) AS n FROM chunks WHERE id LIKE ?1',
      variables: [Variable.withString('%#$attachmentId#%')],
      readsFrom: {chunks},
    ).getSingle();
    return row.read<int>('n');
  }

  Future<List<ChunkRow>> chunksForAttachment(
    String noteId,
    String attachmentId,
  ) {
    return (select(chunks)
          ..where(
            (t) => t.id.like('${attachmentChunkPrefix(noteId, attachmentId)}%'),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.chunkIndex)]))
        .get();
  }

  Future<void> deleteNoteCascade(String id) async {
    await transaction(() async {
      await (delete(chunks)..where((t) => t.noteId.equals(id))).go();
      await (delete(chunkFts)..where((t) => t.noteId.equals(id))).go();
      await (delete(attachments)..where((t) => t.noteId.equals(id))).go();
      await (delete(notes)..where((t) => t.id.equals(id))).go();
      await _pruneUnusedTags();
    });
  }

  Future<ChunkRow?> chunkById(String id) {
    return (select(chunks)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<AttachmentRow>> attachmentsFor(String noteId) {
    return (select(attachments)
          ..where((t) => t.noteId.equals(noteId))
          ..orderBy([(t) => OrderingTerm.asc(t.rowId)]))
        .get();
  }

  Future<AttachmentRow?> attachmentById(String id) {
    return (select(
      attachments,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<int> attachmentCount() async {
    final row = await customSelect(
      'SELECT COUNT(*) AS n FROM attachments',
      readsFrom: {attachments},
    ).getSingle();
    return row.read<int>('n');
  }

  Future<AttachmentRow> insertAttachment(
    AttachmentsCompanion attachment,
  ) async {
    await into(attachments).insert(attachment);
    return (await attachmentById(attachment.id.value))!;
  }

  Future<bool> deleteAttachmentCascade(String id) async {
    return transaction(() async {
      final prefix = '%#$id#%';
      final previous = await _chunkRowIdsWhere('id LIKE ?', [prefix]);
      if (previous.isNotEmpty) {
        final placeholders = List.filled(previous.length, '?').join(', ');
        await customUpdate(
          'DELETE FROM chunk_fts WHERE rowid IN ($placeholders)',
          variables: [for (final rowId in previous) Variable.withInt(rowId)],
          updates: {chunkFts},
        );
      }
      await (delete(chunks)..where((t) => t.id.like(prefix))).go();
      final removed = await (delete(
        attachments,
      )..where((t) => t.id.equals(id))).go();
      return removed > 0;
    });
  }

  Future<List<TagRow>> allTags() {
    return (select(tags)..orderBy([(t) => OrderingTerm.asc(t.name)])).get();
  }

  Future<List<TagRow>> tagsForNote(String noteId) {
    return customSelect(
      '''
      SELECT t.id AS id, t.name AS name
      FROM note_tags nt
      JOIN tags t ON t.id = nt.tag_id
      WHERE nt.note_id = ?1
      ORDER BY t.name
      ''',
      variables: [Variable.withString(noteId)],
      readsFrom: {tags, noteTags},
    ).map(_readTag).get();
  }

  TagRow _readTag(QueryRow row) =>
      TagRow(id: row.read<String>('id'), name: row.read<String>('name'));

  Future<void> setNoteTags(String noteId, Iterable<String> names) {
    final wanted = <String>{};
    for (final name in names) {
      final folded = name.trim().toLowerCase();
      if (folded.isNotEmpty) wanted.add(folded);
    }

    return transaction(() async {
      await (delete(noteTags)..where((t) => t.noteId.equals(noteId))).go();

      for (final name in wanted) {
        final existing = await (select(
          tags,
        )..where((t) => t.name.equals(name))).getSingleOrNull();
        final tagId = existing?.id ?? const Uuid().v4();
        if (existing == null) {
          await into(tags).insert(TagsCompanion.insert(id: tagId, name: name));
        }
        await into(noteTags).insert(
          NoteTagsCompanion.insert(noteId: noteId, tagId: tagId),
          mode: InsertMode.insertOrIgnore,
        );
      }

      await _pruneUnusedTags();
    });
  }

  Future<void> _pruneUnusedTags() async {
    await customUpdate(
      '''
      DELETE FROM tags
      WHERE NOT EXISTS (
        SELECT 1 FROM note_tags nt WHERE nt.tag_id = tags.id
      )
      ''',
      updates: {tags},
    );
  }

  Future<List<String>> noteIdsWithTag(String tagName) {
    return customSelect(
      '''
      SELECT nt.note_id AS note_id
      FROM note_tags nt
      JOIN tags t ON t.id = nt.tag_id
      WHERE t.name = ?1
      ''',
      variables: [Variable.withString(tagName.trim().toLowerCase())],
      readsFrom: {noteTags, tags},
    ).map((row) => row.read<String>('note_id')).get();
  }

  Future<List<KeywordHit>> searchKeyword(
    String ftsQuery,
    int limit, {
    Set<String>? noteIds,
  }) {
    if (noteIds != null && noteIds.isEmpty) {
      return Future.value(const <KeywordHit>[]);
    }
    final scope = noteIds == null
        ? ''
        : ' AND c.note_id IN (${[for (var index = 0; index < noteIds.length; index++) '?${index + 3}'].join(', ')})';
    final variables = <Variable>[
      Variable.withString(ftsQuery),
      Variable.withInt(limit),
      if (noteIds != null) ...noteIds.map(Variable.withString),
    ];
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
      WHERE chunk_fts MATCH ?1$scope
      ORDER BY score
      LIMIT ?2
      ''',
          variables: variables,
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
            attachmentId: attachmentIdOfChunk(row.read<String>('chunk_id')),
          ),
        )
        .get();
  }

  Future<List<KeywordHit>> searchKeywordLike(
    String term,
    int limit, {
    Set<String>? noteIds,
  }) {
    if (noteIds != null && noteIds.isEmpty) {
      return Future.value(const <KeywordHit>[]);
    }
    final scope = noteIds == null
        ? ''
        : ' AND c.note_id IN (${[for (var index = 0; index < noteIds.length; index++) '?${index + 3}'].join(', ')})';
    return customSelect(
          '''
      SELECT c.id     AS chunk_id,
             c.note_id AS note_id,
             c.content AS text,
             c.start_offset AS start_offset,
             c.end_offset   AS end_offset
      FROM chunks c
      WHERE c.content LIKE ?1$scope
      LIMIT ?2
      ''',
          variables: [
            Variable.withString('%$term%'),
            Variable.withInt(limit),
            if (noteIds != null) ...noteIds.map(Variable.withString),
          ],
          readsFrom: {chunks},
        )
        .map(
          (row) => KeywordHit(
            chunkId: row.read<String>('chunk_id'),
            noteId: row.read<String>('note_id'),
            text: row.read<String>('text'),
            start: row.read<int>('start_offset'),
            end: row.read<int>('end_offset'),
            attachmentId: attachmentIdOfChunk(row.read<String>('chunk_id')),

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
          attachmentId: attachmentIdOfChunk(row.readTable(chunks).id),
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

class _NotesAtV4 extends Table with TableInfo {
  _NotesAtV4(this.attachedDatabase, [this._alias]);

  @override
  final GeneratedDatabase attachedDatabase;

  final String? _alias;

  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );

  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    body,
    updatedAt,
    createdAt,
    revision,
  ];

  @override
  String get aliasedName => _alias ?? actualTableName;

  @override
  String get actualTableName => $name;

  static const String $name = 'notes';

  @override
  Set<GeneratedColumn> get $primaryKey => {id};

  @override
  Never map(Map<String, dynamic> data, {String? tablePrefix}) {
    throw UnsupportedError(
      '$runtimeType is a migration shape, not a result set',
    );
  }

  @override
  _NotesAtV4 createAlias(String alias) => _NotesAtV4(attachedDatabase, alias);
}
