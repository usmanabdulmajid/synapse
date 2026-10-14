library;

import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../domain/notebook_file_store.dart';
import 'notebook_export_handoff.dart';
import 'notebook_import_choice.dart';

class PlatformNotebookFileStore implements NotebookFileStore {
  const PlatformNotebookFileStore({
    this.directory,
    this.handOff = shareWithSystemSheet,
    this.picker = pickWithSystemChooser,
  });

  final Future<Directory> Function()? directory;

  final FileHandoff handOff;

  final FilePicker picker;

  Future<Directory> _resolveDirectory() =>
      directory == null ? _defaultDirectory() : directory!();

  static const String exportSuffix = '.synapse.md';

  static Future<Directory> _defaultDirectory() async {
    final documents = await getApplicationDocumentsDirectory();
    return Directory('${documents.path}/synapse-exports');
  }

  @override
  Future<FileWriteOutcome> writeText({
    required String suggestedName,
    required String contents,
  }) async {
    final File file;
    try {
      final folder = await _resolveDirectory();
      await folder.create(recursive: true);
      file = File('${folder.path}/$suggestedName');
      await file.writeAsString(contents, flush: true);
    } on Object catch (error) {
      return FileWriteFailed('The file could not be saved: $error');
    }

    return handOff(path: file.path, name: suggestedName);
  }

  @override
  Future<FileReadOutcome> readChosen() => picker();

  @override
  Future<FileReadOutcome> readLastExport() async {
    try {
      final folder = await _resolveDirectory();
      if (!await folder.exists()) {
        return FileReadFailed(
          'There is nothing to import: no export has been saved in '
          '${folder.path}.',
        );
      }

      final candidates = <FileSystemEntity>[];
      await for (final entry in folder.list()) {
        if (entry is File && entry.path.endsWith(exportSuffix)) {
          candidates.add(entry);
        }
      }
      if (candidates.isEmpty) {
        return FileReadFailed(
          'There is nothing to import: no export has been saved in '
          '${folder.path}.',
        );
      }

      candidates.sort(
        (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
      );
      final newest = candidates.first as File;
      final contents = await newest.readAsString();
      return FileChosen(name: newest.uri.pathSegments.last, contents: contents);
    } on Object catch (error) {
      return FileReadFailed('The file could not be read: $error');
    }
  }
}
