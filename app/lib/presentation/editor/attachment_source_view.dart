import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/back.dart';
import '../../core/failure_exception.dart';
import '../../design/design.dart';
import '../../domain/attachments.dart';
import '../../injection.dart';
import '../../l10n/l10n.dart';
import '../notebook/note_attachments.dart';

typedef _AttachmentSourceKey = ({String noteId, String attachmentId});

final _attachmentSourceTextProvider = FutureProvider.autoDispose
    .family<List<RecognisedTextPassage>, _AttachmentSourceKey>((
      ref,
      key,
    ) async {
      final result = await ref
          .watch(noteRepositoryProvider)
          .recognisedTextOn(key.noteId, key.attachmentId);
      return result.getOrElse((failure) => throw FailureException(failure));
    });

class AttachmentSourceView extends ConsumerWidget {
  const AttachmentSourceView({
    required this.noteId,
    required this.attachmentId,
    this.start,
    this.end,
    super.key,
  });

  final String noteId;
  final String attachmentId;
  final int? start;
  final int? end;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attachments = ref.watch(attachmentsOnNoteProvider(noteId));
    final passages = ref.watch(
      _attachmentSourceTextProvider((
        noteId: noteId,
        attachmentId: attachmentId,
      )),
    );
    return Scaffold(
      appBar: AppBar(
        leading: SynapseBackButton(
          tooltip: context.l10n.editorCloseImage,
          onPressed: () {
            handleBack(context.router.root);
          },
        ),
        title: Text(context.l10n.editorAttachedImage),
      ),
      body: SafeArea(
        child: switch (attachments) {
          AsyncData(:final value) => _content(
            context,
            value,
            passages.asData?.value ?? const <RecognisedTextPassage>[],
          ),
          AsyncError() => _unavailable(context),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }

  Widget _content(
    BuildContext context,
    NoteAttachments attachments,
    List<RecognisedTextPassage> passages,
  ) {
    ImageAttachment? image;
    for (final attachment in attachments.showable) {
      if (attachment.id == attachmentId) {
        image = attachment;
        break;
      }
    }
    if (image == null) return _unavailable(context);

    final text = passages.isEmpty
        ? null
        : _RecognisedTextPanel(passages: passages, start: start, end: end);
    return Column(
      children: [
        Expanded(
          flex: text == null ? 1 : 3,
          child: Center(
            child: InteractiveViewer(
              child: Semantics(
                image: true,
                label: context.l10n.editorAttachedImage,
                child: Image.memory(
                  image.bytes,
                  excludeFromSemantics: true,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stack) => InlineNotice(
                    tone: NoticeTone.error,
                    message: context.l10n.editorImageNotShown,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (text != null) Expanded(flex: 2, child: text),
      ],
    );
  }

  Widget _unavailable(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(SynapseSpacing.lg),
      child: InlineNotice(
        tone: NoticeTone.error,
        message: context.l10n.editorImageNotShown,
      ),
    ),
  );
}

class _RecognisedTextPanel extends StatelessWidget {
  const _RecognisedTextPanel({
    required this.passages,
    required this.start,
    required this.end,
  });

  final List<RecognisedTextPassage> passages;
  final int? start;
  final int? end;

  @override
  Widget build(BuildContext context) {
    final colors = context.synapseColors;
    final style = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: colors.onSurface);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.outlineHairline)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(SynapseSpacing.lg),
        child: SelectionArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final passage in passages) ...[
                Text.rich(
                  TextSpan(style: style, children: _spans(passage, colors)),
                  key: Key('attachment-source-${passage.start}'),
                ),
                if (passage != passages.last)
                  const SizedBox(height: SynapseSpacing.sm),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<InlineSpan> _spans(RecognisedTextPassage passage, SynapseColors colors) {
    final text = passage.text;
    var from = (start ?? 0) - passage.start;
    var to = (end ?? 0) - passage.start;
    if (from < 0) from = 0;
    if (to > text.length) to = text.length;
    if (from >= to) return [TextSpan(text: text)];

    return [
      if (from > 0) TextSpan(text: text.substring(0, from)),
      TextSpan(
        text: text.substring(from, to),
        style: TextStyle(
          backgroundColor: colors.primaryContainer,
          color: colors.onPrimaryContainer,
        ),
      ),
      if (to < text.length) TextSpan(text: text.substring(to)),
    ];
  }
}
