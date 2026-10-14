library;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:share_plus/share_plus.dart' as share;

import '../domain/notebook_file_store.dart';

typedef FileHandoff = Future<FileWriteOutcome> Function({
  required String path,
  required String name,
});

FileWriteOutcome outcomeForShare({
  required share.ShareResultStatus status,
  required String name,
}) => switch (status) {
  share.ShareResultStatus.success => FileWritten(name),
  share.ShareResultStatus.dismissed => const FileWriteCancelled(),
  share.ShareResultStatus.unavailable => FileWritten(name),
};

Future<FileWriteOutcome> shareWithSystemSheet({
  required String path,
  required String name,
}) async {
  try {
    final result = await share.SharePlus.instance.share(
      share.ShareParams(files: [share.XFile(path)], title: name),
    );
    return outcomeForShare(status: result.status, name: name);
  } on Object catch (error) {
    debugPrint('synapse: handing the export to the system failed: $error');
    return const FileWriteFailed(
      'The export was written inside the app, but this device would not pass it '
      'to another app, so it has not left Synapse.',
    );
  }
}
