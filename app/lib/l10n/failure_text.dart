library;

import '../core/failure.dart';
import '../core/failure_exception.dart';
import 'app_localizations.dart';

String failureMessage(AppLocalizations l10n, Failure failure) =>
    switch (failure) {
      StorageFailure() => l10n.errorStorage,
      NoteNotFoundFailure() => l10n.errorNoteNotFound,
      NetworkFailure() => l10n.errorNetwork,
      InvalidKeyFailure() => l10n.errorInvalidKey,
      RateLimitedFailure() => l10n.errorRateLimited,
      ProviderFailure() => l10n.errorProvider,
      EmbeddingMismatchFailure() => l10n.errorEmbeddingMismatch,
      DemoNotesConflict() => l10n.errorDemoConflict,
      ImagePickCancelled() => l10n.errorImagePickCancelled,
      UnreadableAttachmentFailure() => l10n.errorUnreadableAttachment,
      AttachmentTooLargeFailure() => l10n.errorAttachmentTooLarge,
      PhotoPermissionFailure() => l10n.errorPhotoPermission,
      TextRecognitionFailure() => l10n.errorTextRecognition,
      NotebookTransferFailure() => l10n.errorNotebookTransfer,
    };

String errorMessage(AppLocalizations l10n, Object? error) => switch (error) {
  FailureException(:final failure) => failureMessage(l10n, failure),
  final Failure failure => failureMessage(l10n, failure),
  _ => l10n.errorGeneric,
};
