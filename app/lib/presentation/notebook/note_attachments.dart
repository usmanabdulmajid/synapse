library;

import '../../core/failure.dart';
import '../../core/failure_exception.dart';
import '../../domain/attachment_picker.dart';
import '../../domain/attachments.dart';
import '../../injection.dart';
import 'attachment_recognition.dart';
import 'indexing_providers.dart';
import 'notes_providers.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

final attachmentsOnNoteProvider = FutureProvider.autoDispose
    .family<NoteAttachments, String>((ref, noteId) async {
      ref.watch(libraryRevisionProvider);
      final result = await ref
          .watch(noteRepositoryProvider)
          .attachmentsOn(noteId);
      return result.getOrElse((failure) => throw FailureException(failure));
    });

class AttachOutcome {
  const AttachOutcome({this.attachmentId, this.failure});

  final String? attachmentId;

  final Failure? failure;

  bool get stored => attachmentId != null;
}

class AttachmentActions {
  AttachmentActions(this._ref);

  final Ref _ref;

  Future<AttachOutcome> attach(String noteId) async {
    final picked = await _ref.read(imagePickerProvider).pickImageBytes();
    final reading = picked is PickedImage;
    final jobs = _ref.read(recognitionJobsProvider.notifier);
    if (reading) jobs.started(noteId);
    try {
      final result = await _ref
          .read(noteRepositoryProvider)
          .attachImage(noteId: noteId, picked: picked);
      _ref.read(libraryRevisionProvider.notifier).bump();

      if (result.isOk) {
        requestReindex(
          indexer: _ref.read(backgroundIndexerProvider),
          refreshPendingCount: () => refreshPendingCount(_ref),
        );
      }
      if (result.valueOrNull case final stored?) {
        return AttachOutcome(
          attachmentId: stored.id,
          failure: stored.recognitionFailure,
        );
      }
      return switch (result.failureOrNull) {
        final ImagePickCancelled _ => const AttachOutcome(),
        final failure? => AttachOutcome(failure: failure),
        null => const AttachOutcome(),
      };
    } finally {
      if (reading) jobs.finished(noteId);
    }
  }

  Future<void> remove(String attachmentId) async {
    await _ref.read(noteRepositoryProvider).removeAttachment(attachmentId);
    _ref.read(libraryRevisionProvider.notifier).bump();
  }
}

final attachmentActionsProvider = Provider<AttachmentActions>(
  AttachmentActions.new,
);
