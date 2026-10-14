library;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../domain/notebook_file_store.dart';

typedef FilePicker = Future<FileReadOutcome> Function();

Future<FileReadOutcome> readChosenFile(XFile? file) async {
  if (file == null) return const FileReadCancelled();
  final name = nameForChosenFile(file.name);
  try {
    return FileChosen(name: name, contents: await file.readAsString());
  } on Object catch (error) {
    debugPrint('synapse: reading the chosen file failed: $error');
    return FileReadFailed('That file could not be read: $error');
  }
}

String nameForChosenFile(String name) {
  final trimmed = name.trim();
  return trimmed.isEmpty ? 'the chosen file' : trimmed;
}

Future<FileReadOutcome> pickWithSystemChooser() async {
  try {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'Synapse exports',
          extensions: ['md', 'markdown', 'txt'],
          mimeTypes: ['text/markdown', 'text/plain'],
        ),
      ],
    );

    return await readChosenFile(file);
  } on Object catch (error) {
    debugPrint('synapse: asking the platform for a file failed: $error');
    return const FileReadFailed(
      'A file could not be chosen. This device has no file chooser to show.',
    );
  }
}
