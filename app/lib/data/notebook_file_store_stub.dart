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
  Future<FileReadOutcome> readChosen() async =>
      const FileReadFailed('Choosing a file is not available in this build.');

  @override
  Future<FileReadOutcome> readLastExport() async => const FileReadFailed(
    'Reading the app\'s own export folder is not available in this build.',
  );
}
