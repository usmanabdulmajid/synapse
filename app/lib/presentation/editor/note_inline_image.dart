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

const Key inlineImageViewAction = Key('inline-image-view');

const Key inlineImageRemoveAction = Key('inline-image-remove');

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
  bool _selected = false;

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
              selected: _selected,

              onSelect: () => setState(() => _selected = !_selected),
              onView: () => _view(context, attachment),
              onRemove: () {
                setState(() => _selected = false);
                widget.onRemove(widget.attachmentId);
              },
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
    required this.selected,
    required this.onSelect,
    required this.onView,
    required this.onRemove,
  });

  final ImageAttachment attachment;

  final bool selected;

  final VoidCallback onSelect;

  final VoidCallback onView;

  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.synapseColors;
    Widget picture = ConstrainedBox(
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
    if (selected) {
      picture = DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(
            color: colors.focusRing,
            width: SynapseSizing.selectionRing,
          ),
          borderRadius: const BorderRadius.all(
            Radius.circular(SynapseRadius.md),
          ),
        ),
        child: picture,
      );
    }
    return Semantics(
      container: true,
      explicitChildNodes: true,
      image: true,

      label: 'Attached image',
      selected: selected,
      onTap: onSelect,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onSelect,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            picture,
            if (selected)
              Positioned(
                top: SynapseSpacing.none,
                right: SynapseSpacing.none,
                child: _ContextualMenu(onView: onView, onRemove: onRemove),
              ),
          ],
        ),
      ),
    );
  }
}

class _ContextualMenu extends StatelessWidget {
  const _ContextualMenu({required this.onView, required this.onRemove});

  final VoidCallback onView;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.synapseColors;
    return Material(
      color: colors.surface,
      clipBehavior: Clip.antiAlias,
      borderRadius: const BorderRadius.all(Radius.circular(SynapseRadius.md)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: SynapseSizing.tapTargetMin,
            child: IconButton(
              key: inlineImageViewAction,
              icon: const Icon(LucideIcons.maximize),
              tooltip: 'View image',
              onPressed: onView,
            ),
          ),
          SizedBox.square(
            dimension: SynapseSizing.tapTargetMin,
            child: IconButton(
              key: inlineImageRemoveAction,
              icon: const Icon(LucideIcons.trash),
              tooltip: 'Remove image',
              onPressed: onRemove,
            ),
          ),
        ],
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
