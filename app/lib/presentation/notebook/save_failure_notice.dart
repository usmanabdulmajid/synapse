library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter/material.dart';

import '../../design/design.dart';

const Key saveFailureNotice = Key('save-failure-notice');

class SaveFailure {
  const SaveFailure({required this.noteId, required this.reason});

  final String noteId;

  final String reason;
}

class SaveFailureNotice extends Notifier<SaveFailure?> {
  @override
  SaveFailure? build() => null;

  void reportFailure({required String noteId, required String reason}) {
    state = SaveFailure(noteId: noteId, reason: reason);
  }

  void clear() => state = null;
}

final saveFailureNoticeProvider =
    NotifierProvider<SaveFailureNotice, SaveFailure?>(SaveFailureNotice.new);

class SaveFailureBanner extends ConsumerWidget {
  const SaveFailureBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final failure = ref.watch(saveFailureNoticeProvider);
    if (failure == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: SynapseSpacing.lg,
        vertical: SynapseSpacing.sm,
      ),
      child: InlineNotice(
        key: saveFailureNotice,
        tone: NoticeTone.error,
        icon: LucideIcons.circle_alert,

        message:
            'A note could not be saved, so your last edit is only on the note '
            'itself. Open it and try again.',
      ),
    );
  }
}
