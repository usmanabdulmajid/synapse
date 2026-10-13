library;

import '../domain/notebook_file_store.dart';

class PlatformNotebookFileStore implements NotebookFileStore {
  const PlatformNotebookFileStore();

  @override
  Future<FileWriteOutcome> writeText({
    required String suggestedName,
    required String contents,
  }) async =>
      const FileWriteFailed('Saving a file is not available in this build.');

  @override
  Future<FileReadOutcome> readText() async =>
      const FileReadFailed('Choosing a file is not available in this build.');
}
