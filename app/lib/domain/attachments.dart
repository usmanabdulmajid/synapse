library;

import 'dart:typed_data';

import '../core/failure.dart';

class ImageAttachment {
  const ImageAttachment({
    required this.id,
    required this.noteId,
    required this.bytes,
    required this.mimeType,
  });

  final String id;

  final String noteId;

  final String mimeType;

  final Uint8List bytes;

  int get byteLength => bytes.length;

  @override
  bool operator ==(Object other) =>
      other is ImageAttachment &&
      other.id == id &&
      other.noteId == noteId &&
      other.mimeType == mimeType &&
      other.byteLength == byteLength;

  @override
  int get hashCode => Object.hash(id, noteId, mimeType, byteLength);

  @override
  String toString() =>
      'ImageAttachment($id on $noteId, $byteLength bytes, $mimeType)';
}

class StoredAttachment {
  const StoredAttachment({required this.id, this.recognitionFailure});

  final String id;

  final Failure? recognitionFailure;

  @override
  String toString() =>
      'StoredAttachment($id, recognitionFailure: $recognitionFailure)';
}

sealed class AttachmentOutcome {
  const AttachmentOutcome();
}

final class ShowableAttachment extends AttachmentOutcome {
  const ShowableAttachment(this.attachment);

  final ImageAttachment attachment;
}

final class UnreadableAttachment extends AttachmentOutcome {
  const UnreadableAttachment({required this.id, required this.reason});

  final String id;

  final String reason;

  @override
  bool operator ==(Object other) =>
      other is UnreadableAttachment && other.id == id && other.reason == reason;

  @override
  int get hashCode => Object.hash(id, reason);

  @override
  String toString() => 'UnreadableAttachment($id: $reason)';
}

class RecognisedTextPassage {
  const RecognisedTextPassage({
    required this.attachmentId,
    required this.text,
    required this.start,
    required this.end,
  });

  final String attachmentId;

  final String text;

  final int start;

  final int end;

  @override
  bool operator ==(Object other) =>
      other is RecognisedTextPassage &&
      other.attachmentId == attachmentId &&
      other.text == text &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(attachmentId, text, start, end);

  @override
  String toString() =>
      'RecognisedTextPassage($attachmentId @$start..$end, ${text.length} chars)';
}

class AttachmentSummary {
  const AttachmentSummary({required this.total, required this.showable});

  final int total;

  final int showable;

  int get unreadable => total - showable;

  bool get isEmpty => total == 0;

  @override
  bool operator ==(Object other) =>
      other is AttachmentSummary &&
      other.total == total &&
      other.showable == showable;

  @override
  int get hashCode => Object.hash(total, showable);

  @override
  String toString() => 'AttachmentSummary($showable of $total showable)';
}

class NoteAttachments {
  const NoteAttachments({required this.outcomes, required this.summary});

  static const NoteAttachments none = NoteAttachments(
    outcomes: <AttachmentOutcome>[],
    summary: AttachmentSummary(total: 0, showable: 0),
  );

  final List<AttachmentOutcome> outcomes;

  final AttachmentSummary summary;

  List<ImageAttachment> get showable => [
    for (final outcome in outcomes)
      if (outcome is ShowableAttachment) outcome.attachment,
  ];

  List<UnreadableAttachment> get unreadable => [
    for (final outcome in outcomes)
      if (outcome is UnreadableAttachment) outcome,
  ];

  @override
  String toString() => 'NoteAttachments($summary)';
}
