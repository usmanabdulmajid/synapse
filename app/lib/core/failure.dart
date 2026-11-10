library;

sealed class Failure {
  const Failure();

  bool get isRetryable;
}

final class StorageFailure extends Failure {
  const StorageFailure(this.detail);

  final String detail;

  @override
  bool get isRetryable => true;
}

final class NoteNotFoundFailure extends Failure {
  const NoteNotFoundFailure(this.noteId);

  final String noteId;

  @override
  bool get isRetryable => false;
}

final class NetworkFailure extends Failure {
  const NetworkFailure([this.detail = 'request failed']);

  final String detail;

  @override
  bool get isRetryable => true;
}

final class InvalidKeyFailure extends Failure {
  const InvalidKeyFailure([this.detail = 'unauthorized']);

  final String detail;

  @override
  bool get isRetryable => false;
}

final class RateLimitedFailure extends Failure {
  const RateLimitedFailure({this.retryAfter});

  final Duration? retryAfter;

  @override
  bool get isRetryable => true;
}

final class ProviderFailure extends Failure {
  const ProviderFailure(this.detail);

  final String detail;

  @override
  bool get isRetryable => true;
}

final class EmbeddingMismatchFailure extends Failure {
  const EmbeddingMismatchFailure(this.detail);

  final String detail;

  @override
  bool get isRetryable => true;
}

final class DemoNotesConflict extends Failure {
  const DemoNotesConflict(this.detail);

  final String detail;

  @override
  bool get isRetryable => false;
}

final class ImagePickCancelled extends Failure {
  const ImagePickCancelled();

  @override
  bool get isRetryable => true;
}

final class UnreadableAttachmentFailure extends Failure {
  const UnreadableAttachmentFailure(this.detail);

  final String detail;

  @override
  bool get isRetryable => true;
}

final class AttachmentTooLargeFailure extends Failure {
  const AttachmentTooLargeFailure(this.detail);

  final String detail;

  @override
  bool get isRetryable => false;
}

final class PhotoPermissionFailure extends Failure {
  const PhotoPermissionFailure(this.detail);

  final String detail;

  @override
  bool get isRetryable => true;

  @override
  String toString() => 'PhotoPermissionFailure($detail)';
}

final class TextRecognitionFailure extends Failure {
  const TextRecognitionFailure(this.detail, {this.recogniserId});

  final String detail;

  final String? recogniserId;

  @override
  bool get isRetryable => true;

  @override
  String toString() => 'TextRecognitionFailure($detail)';
}

final class NotebookTransferFailure extends Failure {
  const NotebookTransferFailure(this.detail);

  final String detail;

  @override
  bool get isRetryable => true;

  @override
  String toString() => 'NotebookTransferFailure($detail)';
}
