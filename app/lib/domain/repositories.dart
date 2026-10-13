library;

import 'dart:typed_data';

import '../core/result.dart';
import 'attachment_picker.dart';
import 'attachments.dart';
import 'entities.dart';
import 'library.dart';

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

  Future<Result<List<Notebook>>> listNotebooks();

  Future<Result<String>> saveNotebook({String? id, required String name});

  Future<Result<int>> deleteNotebook(String id);

  Future<Result<List<Tag>>> tagsOn(String noteId);

  Future<Result<List<Tag>>> listTags();

  Future<Result<void>> setTagsOn(String noteId, Iterable<String> names);

  Future<Result<void>> setNotebookOn(String noteId, String? notebookId);

  Future<Result<Set<String>>> noteIdsForScope(SearchScope scope);

  Future<Result<NoteAttachments>> attachmentsOn(String noteId);

  Future<Result<String>> attachImage({
    required String noteId,
    required ImagePickResult picked,
    String? description,
  });

  Future<Result<void>> removeAttachment(String attachmentId);

  Future<Result<List<RecognisedTextPassage>>> recognisedTextOn(
    String noteId,
    String attachmentId,
  );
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
