library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/failure.dart';
import '../../design/design.dart';
import '../../domain/attachment_picker.dart';
import '../../domain/attachments.dart';
import '../../injection.dart';
import 'attachment_recognition.dart';
import 'notes_providers.dart';

const Key attachmentFailureNotice = Key('attachment-failure');

const Key attachmentNativeOnlyNotice = Key('attachment-native-only');

const String imageTextNativeOnlyNotice =
    'Reading text out of an image happens on the device, so it is part of the '
    'phone and tablet builds. On the web, an image is attached and shown, and '
    'the words inside it are not searchable.';

class RecognitionProgress extends StatelessWidget {
  const RecognitionProgress({super.key});

  static const String message = 'Reading text from the image…';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;

    return Semantics(
      liveRegion: true,
      child: Row(
        children: [
          Icon(
            LucideIcons.type,
            size: SynapseSizing.glyphSm,
            color: colors.onSurfaceVariant,
          ),
          const SizedBox(width: SynapseSpacing.sm),
          Expanded(child: Text(message, style: theme.textTheme.labelSmall)),
        ],
      ),
    );
  }
}

final attachmentsOnNoteProvider =
    FutureProvider.family<NoteAttachments, String>((ref, noteId) async {
      ref.watch(libraryRevisionProvider);
      final result = await ref
          .watch(noteRepositoryProvider)
          .attachmentsOn(noteId);
      return result.getOrElse((failure) => throw failure.userMessage);
    });

class AttachmentActions {
  AttachmentActions(this._ref);

  final Ref _ref;

  Future<Failure?> attach(String noteId, {String? description}) async {
    final picked = await _ref.read(imagePickerProvider).pickImageBytes();
    final reading = picked is PickedImage;
    final jobs = _ref.read(recognitionJobsProvider.notifier);
    if (reading) jobs.started(noteId);
    try {
      final result = await _ref
          .read(noteRepositoryProvider)
          .attachImage(
            noteId: noteId,
            picked: picked,
            description: description,
          );
      _ref.read(libraryRevisionProvider.notifier).bump();
      return switch (result.failureOrNull) {
        null => null,
        final ImagePickCancelled _ => null,
        final failure => failure,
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

class NoteAttachmentsRegion extends ConsumerStatefulWidget {
  const NoteAttachmentsRegion({
    required this.noteId,
    this.noteTitle,
    super.key,
  });

  final String noteId;

  final String? noteTitle;

  @override
  ConsumerState<NoteAttachmentsRegion> createState() =>
      _NoteAttachmentsRegionState();
}

class _NoteAttachmentsRegionState extends ConsumerState<NoteAttachmentsRegion> {
  final _description = TextEditingController();

  bool _attaching = false;

  bool _removing = false;

  Failure? _failure;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _attach() async {
    if (_attaching) return;
    setState(() {
      _attaching = true;
      _failure = null;
    });
    final failure = await ref
        .read(attachmentActionsProvider)
        .attach(widget.noteId, description: _description.text);
    if (!mounted) return;
    setState(() {
      _attaching = false;
      _failure = failure;

      if (failure == null) _description.clear();
    });
  }

  Future<void> _remove(ImageAttachment attachment) async {
    if (_removing) return;
    setState(() => _removing = true);
    await ref.read(attachmentActionsProvider).remove(attachment.id);
    if (!mounted) return;
    setState(() => _removing = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final attachments = ref.watch(attachmentsOnNoteProvider(widget.noteId));
    final reading = ref.watch(recognitionJobsProvider).contains(widget.noteId);

    final status = <Widget>[
      if (reading) ...[
        const RecognitionProgress(),
        const SizedBox(height: SynapseSpacing.sm),
      ],
      if (!ref.watch(imageTextRecognitionAvailableProvider)) ...[
        const InlineNotice(
          key: attachmentNativeOnlyNotice,
          message: imageTextNativeOnlyNotice,
        ),
        const SizedBox(height: SynapseSpacing.sm),
      ],
    ];

    if (attachments.hasError) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InlineNotice(
            tone: NoticeTone.error,
            message: 'Your images could not be read: ${attachments.error}',
          ),
          const SizedBox(height: SynapseSpacing.sm),
          ...status,
          _AttachControls(
            controller: _description,
            busy: _attaching || _removing,
            onAttach: _attach,
          ),
        ],
      );
    }

    final loaded = attachments.value ?? NoteAttachments.none;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(
            maxHeight: SynapseSizing.controlLg * 2,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final failure in loaded.unreadable) ...[
                  InlineNotice(tone: NoticeTone.error, message: failure.reason),
                  const SizedBox(height: SynapseSpacing.sm),
                ],
                if (_failure case final failure?) ...[
                  InlineNotice(
                    key: attachmentFailureNotice,
                    tone: NoticeTone.error,
                    message: failure.userMessage,
                  ),
                  const SizedBox(height: SynapseSpacing.sm),
                ],
                for (final attachment in loaded.showable) ...[
                  AttachmentThumbnail(
                    attachment: attachment,
                    noteTitle: widget.noteTitle,

                    onRemove: _removing ? null : () => _remove(attachment),
                  ),
                  const SizedBox(height: SynapseSpacing.sm),
                ],
                if (loaded.summary.isEmpty)
                  Text(
                    'No images on this note yet.',
                    style: theme.textTheme.labelSmall,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: SynapseSpacing.xs),
        ...status,
        _AttachControls(
          controller: _description,
          busy: _attaching || _removing,
          onAttach: _attach,
        ),
      ],
    );
  }
}

class _AttachControls extends StatelessWidget {
  const _AttachControls({
    required this.controller,
    required this.busy,
    required this.onAttach,
  });

  final TextEditingController controller;
  final bool busy;
  final VoidCallback onAttach;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: SynapseSizing.fieldSm,
          child: TextField(
            controller: controller,
            decoration: const InputDecoration(
              hintText: 'Describe the image…',
              labelText: 'Image description',
              isDense: true,
            ),
          ),
        ),
        const SizedBox(width: SynapseSpacing.sm),

        ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: SynapseSizing.tapTargetMin,
          ),
          child: TextButton.icon(
            onPressed: busy ? null : onAttach,
            icon: const Icon(LucideIcons.image),
            label: const Text('Add image'),
          ),
        ),
      ],
    );
  }
}

class AttachmentThumbnail extends StatelessWidget {
  const AttachmentThumbnail({
    required this.attachment,
    this.noteTitle,
    this.onRemove,
    super.key,
  });

  final ImageAttachment attachment;

  final String? noteTitle;

  final VoidCallback? onRemove;

  String get announcedName {
    if (attachment.isDescribed) return attachment.description!.trim();
    final title = noteTitle?.trim() ?? '';
    if (title.isEmpty) return 'Image attached to this note';
    return 'Image on “$title”';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      image: true,
      label: announcedName,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.all(
              Radius.circular(SynapseRadius.md),
            ),
            child: Image.memory(
              attachment.bytes,

              excludeFromSemantics: true,
              height: SynapseSizing.controlLg,

              errorBuilder: (context, error, stack) => const InlineNotice(
                tone: NoticeTone.error,
                message: 'This image could not be shown.',
              ),
            ),
          ),
          const SizedBox(width: SynapseSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Text(announcedName, style: theme.textTheme.labelSmall),
                ),
                TextButton.icon(
                  onPressed: onRemove,
                  icon: const Icon(LucideIcons.trash),
                  label: Text('Remove image $announcedName'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
