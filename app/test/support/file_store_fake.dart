library;

import 'package:synapse_app/domain/notebook_file_store.dart';

class FakeNotebookFileStore implements NotebookFileStore {
  FakeNotebookFileStore({
    this.read = const FileReadCancelled(),
    this.lastExport = const FileReadCancelled(),
  });

  FileReadOutcome read;

  FileReadOutcome lastExport;

  FileWriteOutcome? write;

  int opens = 0;

  int lastExportOpens = 0;

  int saves = 0;

  String? writtenName;

  String? writtenContents;

  @override
  Future<FileWriteOutcome> writeText({
    required String suggestedName,
    required String contents,
  }) async {
    saves++;
    writtenName = suggestedName;
    writtenContents = contents;
    return write ?? FileWritten(suggestedName);
  }

  @override
  Future<FileReadOutcome> readChosen() async {
    opens++;
    return read;
  }

  @override
  Future<FileReadOutcome> readLastExport() async {
    lastExportOpens++;
    return lastExport;
  }
}
