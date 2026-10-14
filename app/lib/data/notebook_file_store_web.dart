library;

import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import '../domain/notebook_file_store.dart';

class PlatformNotebookFileStore implements NotebookFileStore {
  const PlatformNotebookFileStore();

  static const Duration _handleLifetime = Duration(seconds: 1);

  static const Duration _chooserTimeout = Duration(minutes: 5);

  @override
  Future<FileWriteOutcome> writeText({
    required String suggestedName,
    required String contents,
  }) async {
    try {
      final bytes = Uint8List.fromList(utf8.encode(contents));
      final parts = <JSAny>[bytes.toJS].toJS;
      final blob = web.Blob(
        parts,
        web.BlobPropertyBag(type: 'text/markdown;charset=utf-8'),
      );
      final url = web.URL.createObjectURL(blob);

      final anchor = web.HTMLAnchorElement()
        ..href = url
        ..download = suggestedName
        ..style.display = 'none';
      web.document.body?.appendChild(anchor);
      anchor.click();
      anchor.remove();

      unawaited(
        Future<void>.delayed(
          _handleLifetime,
          () => web.URL.revokeObjectURL(url),
        ),
      );
      return FileWritten(suggestedName);
    } on Object catch (error) {
      return FileWriteFailed('The browser could not save the file: $error');
    }
  }

  @override
  Future<FileReadOutcome> readChosen() async {
    final input = web.HTMLInputElement()
      ..type = 'file'
      ..accept = '.md,.markdown,.txt,text/markdown,text/plain'
      ..style.display = 'none';
    web.document.body?.appendChild(input);

    final chosen = Completer<web.File?>();
    void choose(web.File? file) {
      if (!chosen.isCompleted) chosen.complete(file);
    }

    input.onChange.listen((_) => choose(input.files?.item(0)));
    input.addEventListener('cancel', ((web.Event _) => choose(null)).toJS);
    input.click();

    final web.File? file;
    try {
      file = await chosen.future.timeout(
        _chooserTimeout,
        onTimeout: () => null,
      );
    } finally {
      input.remove();
    }

    if (file == null) return const FileReadCancelled();

    try {
      final text = await file.text().toDart;
      return FileChosen(name: file.name, contents: text.toDart);
    } on Object catch (error) {
      return FileReadFailed('That file could not be read: $error');
    }
  }

  @override
  Future<FileReadOutcome> readLastExport() async => const FileReadFailed(
    'This build has no folder of its own to read: in a browser an export is a '
    'download, so use "Choose a file to import" and pick it from where your '
    'browser saved it.',
  );
}
