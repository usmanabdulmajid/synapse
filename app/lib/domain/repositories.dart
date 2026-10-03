library;

import 'dart:typed_data';

import '../core/result.dart';
import 'entities.dart';

abstract interface class NoteRepository {
  Future<Result<List<Note>>> listNotes();

  Future<Result<Note>> getNote(String id);

  Future<Result<Note>> saveNote(Note note);

  Future<Result<void>> deleteNote(String id);

  Future<Result<List<RetrievedPassage>>> searchKeyword(
    String query, {
    int limit,
  });

  Future<Result<List<Chunk>>> pendingChunks({int limit});

  Future<Result<void>> storeEmbeddings(Map<String, Float32List> byChunkId);

  Future<Result<List<Chunk>>> embeddedChunks();

  Future<Result<int>> markStaleEmbeddings(String currentProviderId);

  Future<Result<Chunk>> getChunk(String chunkId);
}

abstract interface class EmbeddingProvider {
  String get providerId;

  int get dimensions;

  Future<Result<List<Float32List>>> embed(List<String> texts);

  Future<Result<Float32List>> embedOne(String text);
}

abstract interface class LlmProvider {
  String get providerId;

  Stream<Result<String>> streamCompletion(String prompt);

  Future<bool> isConfigured();
}

abstract interface class SecretStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);
}

abstract interface class VectorSearch {
  Future<List<VectorHit>> search(
    List<double> queryVector, {
    int limit,
    double minScore,
  });
}
