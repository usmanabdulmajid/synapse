library;

sealed class Failure {
  const Failure();

  String get userMessage;

  bool get isRetryable;
}

final class StorageFailure extends Failure {
  const StorageFailure(this.detail);

  final String detail;

  @override
  String get userMessage => 'Could not read your notes. Restart the app.';

  @override
  bool get isRetryable => true;
}

final class NoteNotFoundFailure extends Failure {
  const NoteNotFoundFailure(this.noteId);

  final String noteId;

  @override
  String get userMessage => 'That note is not in your notebook.';

  @override
  bool get isRetryable => false;
}

final class NetworkFailure extends Failure {
  const NetworkFailure([this.detail = 'request failed']);

  final String detail;

  @override
  String get userMessage => 'You appear to be offline.';

  @override
  bool get isRetryable => true;
}

final class InvalidKeyFailure extends Failure {
  const InvalidKeyFailure([this.detail = 'unauthorized']);

  final String detail;

  @override
  String get userMessage => 'That API key was rejected. Check it and retry.';

  @override
  bool get isRetryable => false;
}

final class RateLimitedFailure extends Failure {
  const RateLimitedFailure({this.retryAfter});

  final Duration? retryAfter;

  @override
  String get userMessage => 'Rate limited by the provider. Try again shortly.';

  @override
  bool get isRetryable => true;
}

final class ProviderFailure extends Failure {
  const ProviderFailure(this.detail);

  final String detail;

  @override
  String get userMessage => 'The model provider returned an unusable reply.';

  @override
  bool get isRetryable => true;
}

final class EmbeddingMismatchFailure extends Failure {
  const EmbeddingMismatchFailure(this.detail);

  final String detail;

  @override
  String get userMessage => 'Re-indexing your notes for a new embedder.';

  @override
  bool get isRetryable => true;
}

final class DemoNotebookConflict extends Failure {
  const DemoNotebookConflict(this.detail);

  final String detail;

  @override
  String get userMessage => detail;

  @override
  bool get isRetryable => false;
}

final class ImagePickCancelled extends Failure {
  const ImagePickCancelled();

  @override
  String get userMessage => 'No image was chosen.';

  @override
  bool get isRetryable => true;
}

final class UnreadableAttachmentFailure extends Failure {
  const UnreadableAttachmentFailure(this.detail);

  final String detail;

  @override
  String get userMessage => detail;

  @override
  bool get isRetryable => true;
}

final class AttachmentTooLargeFailure extends Failure {
  const AttachmentTooLargeFailure(this.detail);

  final String detail;

  @override
  String get userMessage => detail;

  @override
  bool get isRetryable => false;
}

final class PhotoPermissionFailure extends Failure {
  const PhotoPermissionFailure(this.detail);

  final String detail;

  @override
  String get userMessage => detail;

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
  String get userMessage => detail;

  @override
  bool get isRetryable => true;

  @override
  String toString() => 'TextRecognitionFailure($detail)';
}

final class NotebookTransferFailure extends Failure {
  const NotebookTransferFailure(this.detail);

  final String detail;

  @override
  String get userMessage => detail;

  @override
  bool get isRetryable => true;

  @override
  String toString() => 'NotebookTransferFailure($detail)';
}
