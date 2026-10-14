library;

abstract interface class NotebookFileStore {
  Future<FileWriteOutcome> writeText({
    required String suggestedName,
    required String contents,
  });

  Future<FileReadOutcome> readChosen();

  Future<FileReadOutcome> readLastExport();
}

sealed class FileWriteOutcome {
  const FileWriteOutcome();
}

final class FileWritten extends FileWriteOutcome {
  const FileWritten(this.name);

  final String name;

  @override
  String toString() => 'FileWritten($name)';
}

final class FileWriteCancelled extends FileWriteOutcome {
  const FileWriteCancelled();

  @override
  String toString() => 'FileWriteCancelled()';
}

final class FileWriteFailed extends FileWriteOutcome {
  const FileWriteFailed(this.detail);

  final String detail;

  @override
  String toString() => 'FileWriteFailed($detail)';
}

sealed class FileReadOutcome {
  const FileReadOutcome();
}

final class FileChosen extends FileReadOutcome {
  const FileChosen({required this.name, required this.contents});

  final String name;

  final String contents;

  @override
  String toString() => 'FileChosen($name, ${contents.length} chars)';
}

final class FileReadCancelled extends FileReadOutcome {
  const FileReadCancelled();

  @override
  String toString() => 'FileReadCancelled()';
}

final class FileReadFailed extends FileReadOutcome {
  const FileReadFailed(this.detail);

  final String detail;

  @override
  String toString() => 'FileReadFailed($detail)';
}
