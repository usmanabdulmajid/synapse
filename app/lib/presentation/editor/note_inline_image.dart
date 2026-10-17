library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/design.dart';
import '../../domain/attachments.dart';
import '../notebook/note_attachments.dart';

const String inlineImageMissingMessage = 'Image not available';

const Key inlineImageFailureNotice = Key('inline-image-failure');

const Key inlineImageRemoveControl = Key('inline-image-remove-control');

final inlineAttachmentProvider =
    Provider.family<AsyncValue<ImageAttachment?>, (String, String)>((ref, key) {
      final (noteId, attachmentId) = key;
      final attachments = ref.watch(attachmentsOnNoteProvider(noteId));
      return inlineAttachmentFrom(attachments, attachmentId);
    });

@visibleForTesting
AsyncValue<ImageAttachment?> inlineAttachmentFrom(
  AsyncValue<NoteAttachments> attachments,
  String attachmentId,
) {
  for (final outcome
      in attachments.value?.outcomes ?? const <AttachmentOutcome>[]) {
    if (outcome is ShowableAttachment &&
        outcome.attachment.id == attachmentId) {
      return AsyncData<ImageAttachment?>(outcome.attachment);
    }
  }
  if (attachments.isLoading) return const AsyncLoading<ImageAttachment?>();
  if (attachments.hasError) {
    return AsyncError<ImageAttachment?>(
      attachments.error!,
      attachments.stackTrace!,
    );
  }
  return const AsyncData<ImageAttachment?>(null);
}

class InlineAttachmentImage extends ConsumerStatefulWidget {
  const InlineAttachmentImage({
    required this.noteId,
    required this.attachmentId,
    required this.onRemove,
    super.key,
  });

  final String noteId;

  final String attachmentId;

  final void Function(String attachmentId) onRemove;

  @override
  ConsumerState<InlineAttachmentImage> createState() =>
      _InlineAttachmentImageState();
}

class _InlineAttachmentImageState extends ConsumerState<InlineAttachmentImage> {
  @override
  Widget build(BuildContext context) {
    final resolved = ref.watch(
      inlineAttachmentProvider((widget.noteId, widget.attachmentId)),
    );
    return resolved.when(
      data: (attachment) => attachment == null
          ? const InlineNotice(message: inlineImageMissingMessage)
          : _Image(
              attachment: attachment,

              onView: () => _view(context, attachment),

              onRemove: () => widget.onRemove(widget.attachmentId),
            ),
      loading: () => const _Placeholder(),

      error: (error, _) => InlineNotice(
        tone: NoticeTone.error,
        message: 'The image could not be read: $error',
      ),
    );
  }

  void _view(BuildContext context, ImageAttachment attachment) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => _FullImageView(attachment: attachment),
      ),
    );
  }
}

class _Image extends StatelessWidget {
  const _Image({
    required this.attachment,
    required this.onView,
    required this.onRemove,
  });

  final ImageAttachment attachment;

  final VoidCallback onView;

  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final picture = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: SynapseSizing.controlLg,
        maxHeight: SynapseSizing.imageMax,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(SynapseRadius.md)),
        child: Image.memory(
          attachment.bytes,

          excludeFromSemantics: true,
          width: double.infinity,
          fit: BoxFit.contain,

          errorBuilder: (context, error, stack) => const InlineNotice(
            tone: NoticeTone.error,
            message:
                '$inlineImageMissingMessage: this image could not be '
                'shown.',
          ),
        ),
      ),
    );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      image: true,

      label: 'Attached image',
      onTap: onView,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onView,
            child: picture,
          ),
          Positioned(
            top: SynapseSpacing.none,
            right: SynapseSpacing.none,
            child: _RemoveControl(onRemove: onRemove),
          ),
        ],
      ),
    );
  }
}

class _RemoveControl extends StatelessWidget {
  const _RemoveControl({required this.onRemove});

  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.synapseColors;
    return Semantics(
      button: true,
      label: 'Remove image',
      child: Tooltip(
        message: 'Remove image',

        excludeFromSemantics: true,
        child: SizedBox.square(
          key: inlineImageRemoveControl,
          dimension: SynapseSizing.tapTargetMin,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onRemove,
            child: Center(
              child: Material(
                color: colors.error,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: SizedBox.square(
                  dimension: SynapseSizing.controlSm,
                  child: Icon(
                    LucideIcons.x,
                    size: SynapseSizing.glyphSm,
                    color: colors.onError,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FullImageView extends StatelessWidget {
  const _FullImageView({required this.attachment});

  final ImageAttachment attachment;

  @override
  Widget build(BuildContext context) {
    final colors = context.synapseColors;
    return Scaffold(
      backgroundColor: colors.canvas,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrow_left),
          tooltip: 'Close image',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Center(
        child: InteractiveViewer(
          child: Semantics(
            image: true,
            label: 'Attached image',
            child: Image.memory(
              attachment.bytes,
              excludeFromSemantics: true,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stack) => const InlineNotice(
                tone: NoticeTone.error,
                message:
                    '$inlineImageMissingMessage: this image could not be '
                    'shown.',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading image',
      child: Container(
        height: SynapseSizing.controlLg,
        alignment: AlignmentDirectional.centerStart,
        child: const SizedBox(
          width: SynapseSizing.glyphSm,
          height: SynapseSizing.glyphSm,
          child: CircularProgressIndicator(
            strokeWidth: SynapsePaper.creaseWidth,
          ),
        ),
      ),
    );
  }
}

class InlineImageEmbedBuilder extends quill.EmbedBuilder {
  const InlineImageEmbedBuilder({required this.noteId, required this.onRemove});

  final String noteId;

  final void Function(String attachmentId) onRemove;

  @override
  String get key => quill.BlockEmbed.imageType;

  @override
  Widget build(BuildContext context, quill.EmbedContext embedContext) {
    final id = '${embedContext.node.value.data}';
    return InlineAttachmentImage(
      noteId: noteId,
      attachmentId: id,
      onRemove: onRemove,
    );
  }
}
