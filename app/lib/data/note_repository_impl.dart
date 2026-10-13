library;

import 'dart:typed_data';

import 'package:drift/drift.dart';
import 'package:synapse_core/synapse_core.dart';
import 'package:uuid/uuid.dart';

import '../core/failure.dart';
import '../core/result.dart';
import '../domain/attachment_picker.dart';
import '../domain/attachments.dart';
import '../domain/entities.dart';
import '../domain/library.dart';
import '../domain/repositories.dart';
import '../domain/text_extraction.dart';
import 'app_database.dart';
import 'content_hash.dart';
import 'fts_query.dart';
import 'text_recognition.dart';
import 'vector_codec.dart';

class DriftNoteRepository implements NoteRepository {
  DriftNoteRepository({
    required this.database,
    required this.embeddingProviderId,
    this.chunker = const TextChunker(),
    this.textExtractor = const SubstituteTextExtractor(),
  });

  final AppDatabase database;

  final String embeddingProviderId;

  final TextChunker chunker;

  final TextExtractor textExtractor;

  @override
  Future<Result<List<Note>>> listNotes() => guardAsync(() async {
    final rows = await database.allNotes();
    return rows.map(_toNote).toList(growable: false);
  });

  @override
  Future<Result<Note>> getNote(String id) async {
    final row = await database.noteById(id);
    if (row == null) return Err(NoteNotFoundFailure(id));
    return Ok(_toNote(row));
  }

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

      notebookId: (await database.noteById(note.id))?.notebookId,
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

  @override
  Future<Result<List<Notebook>>> listNotebooks() => guardAsync(() async {
    final rows = await database.allNotebooks();
    final counts = await database.noteCountByNotebook();
    return [
      for (final row in rows)
        Notebook(id: row.id, name: row.name, noteCount: counts[row.id] ?? 0),
    ];
  });

  @override
  Future<Result<String>> saveNotebook({String? id, required String name}) =>
      guardAsync(() => database.upsertNotebook(id: id, name: name));

  @override
  Future<Result<int>> deleteNotebook(String id) =>
      guardAsync(() => database.deleteNotebook(id));

  @override
  Future<Result<List<Tag>>> tagsOn(String noteId) => guardAsync(() async {
    final rows = await database.tagsForNote(noteId);
    return [for (final row in rows) Tag(id: row.id, name: row.name)];
  });

  @override
  Future<Result<List<Tag>>> listTags() => guardAsync(() async {
    final rows = await database.allTags();
    return [for (final row in rows) Tag(id: row.id, name: row.name)];
  });

  @override
  Future<Result<void>> setTagsOn(String noteId, Iterable<String> names) =>
      guardAsync(() => database.setNoteTags(noteId, names));

  @override
  Future<Result<void>> setNotebookOn(String noteId, String? notebookId) =>
      guardAsync(() => database.setNoteNotebook(noteId, notebookId));

  @override
  Future<Result<Set<String>>> noteIdsForScope(SearchScope scope) =>
      guardAsync(() async {
        return switch (scope) {
          NotesScope() => {for (final row in await database.allNotes()) row.id},
          final NotebookScope narrow => (await database.noteIdsInNotebook(
            narrow.notebookId,
          )).toSet(),
          final TagScope narrow => (await database.noteIdsWithTag(
            narrow.tagName,
          )).toSet(),
        };
      });

  @override
  Future<Result<NoteAttachments>> attachmentsOn(String noteId) =>
      guardAsync(() async {
        final rows = await database.attachmentsFor(noteId);
        final outcomes = <AttachmentOutcome>[];
        var showable = 0;

        for (final row in rows) {
          final format = ImageFormat.detect(row.bytes);
          if (format == null) {
            outcomes.add(
              UnreadableAttachment(
                id: row.id,
                reason:
                    'The stored image on this note could not be read, so it is '
                    'not shown.',
              ),
            );
            continue;
          }
          showable++;
          outcomes.add(
            ShowableAttachment(
              ImageAttachment(
                id: row.id,
                noteId: row.noteId,
                description: row.description,
                mimeType: row.mimeType,
                bytes: row.bytes,
              ),
            ),
          );
        }

        return NoteAttachments(
          outcomes: outcomes,
          summary: AttachmentSummary(total: rows.length, showable: showable),
        );
      });

  @override
  Future<Result<String>> attachImage({
    required String noteId,
    required ImagePickResult picked,
    String? description,
  }) => guardAsync(() async {
    final bytes = switch (picked) {
      PickedImage(:final bytes) => bytes,

      CancelledPick() => throw const ImagePickCancelled(),
      FailedPick(:final detail) => throw UnreadableAttachmentFailure(detail),

      DeniedPick(:final detail) => throw PhotoPermissionFailure(detail),
    };

    if (bytes.length > maxAttachmentBytes) {
      throw AttachmentTooLargeFailure(
        'That image is ${inMebibytes(bytes.length)}, which is over the '
        '${inMebibytes(maxAttachmentBytes)} limit for one attachment.',
      );
    }

    final format = ImageFormat.detect(bytes);
    if (format == null) {
      throw const UnreadableAttachmentFailure(
        'That file is not an image this app can show. Attach a PNG, JPEG, GIF '
        'or WebP.',
      );
    }

    final id = const Uuid().v4();
    final cleaned = description?.trim();

    await database.insertAttachment(
      AttachmentsCompanion.insert(
        id: id,
        noteId: noteId,
        description: Value(cleaned == null || cleaned.isEmpty ? null : cleaned),
        mimeType: format.mimeType,
        bytes: bytes,
        byteLength: bytes.length,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );

    await _indexRecognisedText(noteId: noteId, attachmentId: id, bytes: bytes);
    return id;
  });

  Future<void> _indexRecognisedText({
    required String noteId,
    required String attachmentId,
    required Uint8List bytes,
  }) async {
    final recognised = await textExtractor.extract(bytes);

    if (await database.attachmentById(attachmentId) == null) return;

    if (recognised.isErr) {
      final failure = recognised.failureOrNull!;

      throw failure is TextRecognitionFailure && failure.recogniserId == null
          ? TextRecognitionFailure(
              failure.detail,
              recogniserId: textExtractor.recogniserId,
            )
          : failure;
    }

    final imageText = recognised.valueOrNull;
    if (imageText == null || imageText.passages.isEmpty) return;

    final companions = <ChunksCompanion>[];
    for (final (index, passage) in imageText.passages.indexed) {
      if (passage.text.trim().isEmpty) continue;

      final start = passage.start;
      final end = passage.end;
      if (start < 0 ||
          start > end ||
          end > imageText.text.length ||
          imageText.text.substring(start, end) != passage.text) {
        continue;
      }

      companions.add(
        ChunksCompanion.insert(
          id: AppDatabase.attachmentChunkId(noteId, attachmentId, index),
          noteId: noteId,
          chunkIndex: index,
          content: passage.text,

          startOffset: start,
          endOffset: end,
          contentHash: contentHash(passage.text),
        ),
      );
    }

    if (companions.isEmpty) return;
    await database.storeAttachmentChunks(noteId, attachmentId, companions);
  }

  @override
  Future<Result<void>> removeAttachment(String attachmentId) =>
      guardAsync(() async {
        final removed = await database.deleteAttachmentCascade(attachmentId);
        if (!removed) {
          throw StateError('No attachment with id "$attachmentId".');
        }

        await database.pruneOrphanEmbeddings();
      });

  @override
  Future<Result<List<RecognisedTextPassage>>> recognisedTextOn(
    String noteId,
    String attachmentId,
  ) => guardAsync(() async {
    final rows = await database.chunksForAttachment(noteId, attachmentId);
    return [
      for (final row in rows)
        RecognisedTextPassage(
          attachmentId: attachmentId,
          text: row.content,
          start: row.startOffset,
          end: row.endOffset,
        ),
    ];
  });

  Note _toNote(NoteRow row) => Note(
    id: row.id,
    title: row.title,
    body: row.body,
    updatedAt: DateTime.fromMillisecondsSinceEpoch(row.updatedAt),
    createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt),
    notebookId: row.notebookId,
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

          attachmentId: hit.attachmentId,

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
