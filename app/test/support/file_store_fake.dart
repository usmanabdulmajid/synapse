library;

import 'package:synapse_app/domain/notebook_file_store.dart';

class FakeNotebookFileStore implements NotebookFileStore {
  FakeNotebookFileStore({this.read = const FileReadCancelled()});

  FileReadOutcome read;

  FileWriteOutcome? write;

  int opens = 0;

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
  Future<FileReadOutcome> readText() async {
    opens++;
    return read;
  }
}
