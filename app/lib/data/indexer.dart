library;

import 'dart:typed_data';

import '../core/failure.dart';
import '../core/result.dart';
import '../domain/entities.dart';
import '../domain/repositories.dart';
import 'sample_notes.dart';
import 'vector_search_service.dart';

class IndexSummary {
  const IndexSummary({
    required this.embedded,
    required this.remaining,
    required this.batches,
  });

  final int embedded;

  final int remaining;

  final int batches;

  bool get isComplete => remaining == 0;

  @override
  String toString() =>
      'IndexSummary(embedded: $embedded, remaining: $remaining, '
      'batches: $batches)';
}

class NoteIndexer {
  NoteIndexer({
    required this.repository,
    required this.embedder,
    this.vectorSearch,
    this.maxBatches = 64,
  });

  final NoteRepository repository;

  final EmbeddingProvider embedder;

  final VectorSearchService? vectorSearch;

  final int maxBatches;

  Future<Result<IndexSummary>> indexPending({int batchSize = 32}) async {
    try {
      var embedded = 0;
      var batches = 0;
      var remaining = 0;

      while (batches < maxBatches) {
        final pendingResult = await repository.pendingChunks(limit: batchSize);
        final pending = pendingResult.valueOrNull;
        if (pendingResult.isErr) return Err(pendingResult.failureOrNull!);
        if (pending == null || pending.isEmpty) {
          remaining = 0;
          break;
        }

        final texts = [for (final chunk in pending) chunk.text];
        final vectorsResult = await embedder.embed(texts);
        if (vectorsResult.isErr) return Err(vectorsResult.failureOrNull!);
        final vectors = vectorsResult.valueOrNull;
        if (vectors == null || vectors.length != pending.length) {
          return Err(
            ProviderFailure(
              'embedder returned ${vectors?.length ?? 0} vectors for '
              '${pending.length} chunks',
            ),
          );
        }

        final byChunkId = <String, Float32List>{
          for (var i = 0; i < pending.length; i++) pending[i].id: vectors[i],
        };
        final stored = await repository.storeEmbeddings(byChunkId);
        if (stored.isErr) return Err(stored.failureOrNull!);

        embedded += await _countStored(byChunkId);
        batches++;

        final leftResult = await repository.pendingChunks(limit: 1);
        remaining = (leftResult.valueOrNull ?? const <Chunk>[]).length;
        if (remaining == 0) break;
      }

      await vectorSearch?.refresh();
      return Ok(
        IndexSummary(
          embedded: embedded,
          remaining: remaining,
          batches: batches,
        ),
      );
    } on Object catch (error) {
      return Err(StorageFailure('indexing failed: $error'));
    }
  }

  Future<int> _countStored(Map<String, Float32List> byChunkId) async {
    final distinctHashes = <String>{};
    for (final chunkId in byChunkId.keys) {
      final chunk = await repository.getChunk(chunkId);
      final found = chunk.valueOrNull;
      if (found != null) distinctHashes.add(found.contentHash);
    }
    return distinctHashes.length;
  }
}

class DemoNotes {
  DemoNotes({required this.repository, required this.indexer});

  final NoteRepository repository;

  final NoteIndexer indexer;

  int get noteCount => sampleNotes.length;

  Future<Result<IndexSummary>> load({bool replaceExisting = false}) async {
    try {
      final existingResult = await repository.listNotes();
      final existing = existingResult.valueOrNull ?? const <Note>[];
      if (existing.isNotEmpty && !replaceExisting) {
        return const Err(
          DemoNotesConflict(
            'This library already has notes, so the sample notes were not '
            'added — they would have been mixed in with your own.',
          ),
        );
      }

      if (replaceExisting) {
        for (final note in existing) {
          await repository.deleteNote(note.id);
        }
      }

      final now = DateTime.now();
      for (final sample in sampleNotes) {
        await repository.saveNote(
          Note(
            id: sample.id,
            title: sample.title,
            body: sample.body,
            updatedAt: now.subtract(Duration(days: sample.daysAgo)),
            createdAt: now.subtract(Duration(days: sample.daysAgo)),
            paper: sample.paper,
          ),
        );
      }

      return await indexer.indexPending();
    } on Object catch (error) {
      return Err(StorageFailure('could not load the sample notes: $error'));
    }
  }

  Future<Result<int>> clearAll() async {
    try {
      final existing =
          (await repository.listNotes()).valueOrNull ?? const <Note>[];
      for (final note in existing) {
        final deleted = await repository.deleteNote(note.id);
        if (deleted.isErr) return Err(deleted.failureOrNull!);
      }
      return Ok(existing.length);
    } on Object catch (error) {
      return Err(StorageFailure('could not clear the notes: $error'));
    }
  }
}

class DemoStartup {
  const DemoStartup({required this.demo, required this.seedOnStartup});

  final DemoNotes demo;

  final bool seedOnStartup;

  Future<Result<int>> run() async {
    if (!seedOnStartup) return const Ok(0);

    final existing = await demo.repository.listNotes();
    if (existing.isErr) return Err(existing.failureOrNull!);

    if ((existing.valueOrNull ?? const <Note>[]).isNotEmpty) return const Ok(0);

    final loaded = await demo.load();
    return loaded.map((_) => demo.noteCount);
  }
}
