library;

abstract interface class NoteSharer {
  Future<NoteShareOutcome> share({required String title, required String body});
}

sealed class NoteShareOutcome {
  const NoteShareOutcome();
}

final class NoteShared extends NoteShareOutcome {
  const NoteShared();
}

final class NoteShareDismissed extends NoteShareOutcome {
  const NoteShareDismissed();
}

final class NoteShareFailed extends NoteShareOutcome {
  const NoteShareFailed(this.message);

  final String message;
}

String noteShareText({required String title, required String body}) {
  final heading = title.trim();
  final text = body.trim();
  if (heading.isEmpty) return text;
  if (text.isEmpty) return heading;
  return '$heading\n\n$text';
}
