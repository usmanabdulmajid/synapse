library;

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/design.dart';
import '../../domain/attachments.dart';
import '../notebook/note_attachments.dart';

const String inlineImageMissingMessage = 'Image not available';

const Key inlineImageFailureNotice = Key('inline-image-failure');

final inlineAttachmentProvider =
    Provider.family<AsyncValue<ImageAttachment?>, (String, String)>((ref, key) {
      final (noteId, attachmentId) = key;
      return ref.watch(attachmentsOnNoteProvider(noteId)).whenData((
        attachments,
      ) {
        for (final outcome in attachments.outcomes) {
          if (outcome is ShowableAttachment &&
              outcome.attachment.id == attachmentId) {
            return outcome.attachment;
          }
        }
        return null;
      });
    });

class InlineAttachmentImage extends ConsumerWidget {
  const InlineAttachmentImage({
    required this.noteId,
    required this.attachmentId,
    super.key,
  });

  final String noteId;

  final String attachmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resolved = ref.watch(
      inlineAttachmentProvider((noteId, attachmentId)),
    );
    return resolved.when(
      data: (attachment) => attachment == null
          ? const InlineNotice(message: inlineImageMissingMessage)
          : _Image(attachment: attachment),
      loading: () => const _Placeholder(),

      error: (error, _) => InlineNotice(
        tone: NoticeTone.error,
        message: '$inlineImageMissingMessage: $error',
      ),
    );
  }
}

class _Image extends StatelessWidget {
  const _Image({required this.attachment});

  final ImageAttachment attachment;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,

      label: 'Attached image',
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: SynapseSizing.imageMax),
        child: ClipRRect(
          borderRadius: const BorderRadius.all(
            Radius.circular(SynapseRadius.md),
          ),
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
  const InlineImageEmbedBuilder({required this.noteId});

  final String noteId;

  @override
  String get key => quill.BlockEmbed.imageType;

  @override
  Widget build(BuildContext context, quill.EmbedContext embedContext) {
    final id = '${embedContext.node.value.data}';
    return InlineAttachmentImage(noteId: noteId, attachmentId: id);
  }
}
