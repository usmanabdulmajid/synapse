library;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:share_plus/share_plus.dart' as share_plus;

import '../domain/note_sharing.dart';

NoteShareOutcome outcomeForNoteShare(share_plus.ShareResultStatus status) =>
    switch (status) {
      share_plus.ShareResultStatus.success => const NoteShared(),
      share_plus.ShareResultStatus.dismissed => const NoteShareDismissed(),
      share_plus.ShareResultStatus.unavailable => const NoteShared(),
    };

class PlatformNoteSharer implements NoteSharer {
  const PlatformNoteSharer();

  @override
  Future<NoteShareOutcome> share({
    required String title,
    required String body,
  }) async {
    try {
      final result = await share_plus.SharePlus.instance.share(
        share_plus.ShareParams(
          text: noteShareText(title: title, body: body),
          title: title,
        ),
      );
      return outcomeForNoteShare(result.status);
    } on Object catch (error) {
      debugPrint('synapse: handing a note to the share sheet failed: $error');
      return const NoteShareFailed(
        'This device would not pass the note to another app, so it has not left '
        'Synapse.',
      );
    }
  }
}
