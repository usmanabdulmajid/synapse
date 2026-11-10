library;

import '../../l10n/l10n.dart';
import '../tokens/color_tokens.dart';
import '../tokens/scales.dart';
import 'inline_notice.dart';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:synapse_core/synapse_core.dart';

typedef MarkdownImageBuilder = Widget? Function(
  BuildContext context,
  MarkdownImage image,
);

Widget? renderedBody(
  String source, {
  MarkdownImageBuilder? imageBuilder,
  Color? ink,
}) {
  if (!containsMarkup(source)) return null;
  return MarkdownView(source, imageBuilder: imageBuilder, ink: ink);
}

class MarkdownView extends StatelessWidget {
  const MarkdownView(this.source, {super.key, this.imageBuilder, this.ink});

  final String source;

  final MarkdownImageBuilder? imageBuilder;

  final Color? ink;

  @override
  Widget build(BuildContext context) {
    final List<MarkdownBlock> blocks;
    try {
      blocks = const MarkdownParser().parse(source);
    } on Object {
      return Text(
        source,
        style: _withInk(Theme.of(context).textTheme.bodyMedium, ink),
      );
    }
    if (blocks.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < blocks.length; index++) ...[
          if (index > 0) const SizedBox(height: SynapseSpacing.md),
          _MarkdownBlockView(
            blocks[index],
            imageBuilder: imageBuilder,
            ink: ink,
          ),
        ],
      ],
    );
  }
}

class _MarkdownBlockView extends StatelessWidget {
  const _MarkdownBlockView(this.block, {this.imageBuilder, this.ink});

  final MarkdownBlock block;

  final MarkdownImageBuilder? imageBuilder;

  final Color? ink;

  @override
  Widget build(BuildContext context) {
    return switch (block) {
      MarkdownHeading(:final level, :final spans) => Text.rich(
        inlineText(
          spans,
          _withInk(_headingStyle(Theme.of(context), level), ink),
        ),
      ),
      MarkdownParagraph(:final spans) => Text.rich(
        inlineText(
          spans,
          _withInk(Theme.of(context).textTheme.bodyMedium, ink),
        ),
      ),
      MarkdownListItem(:final spans, :final ordered, :final ordinal) => Padding(
        padding: const EdgeInsets.only(bottom: SynapseSpacing.xs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: SynapseSizing.controlSm,
              child: Text(
                ordered ? '${ordinal ?? 1}.' : '•',
                style: _withInk(Theme.of(context).textTheme.bodyMedium, ink),
              ),
            ),
            Expanded(
              child: Text.rich(
                inlineText(
                  spans,
                  _withInk(Theme.of(context).textTheme.bodyMedium, ink),
                ),
              ),
            ),
          ],
        ),
      ),
      MarkdownChecklistItem(:final spans, :final checked) => Padding(
        padding: const EdgeInsets.only(bottom: SynapseSpacing.xs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: SynapseSizing.controlSm,
              child: Icon(
                checked ? LucideIcons.square_check : LucideIcons.square,
                size: SynapseSizing.glyphSm,
                color:
                    ink ??
                    (checked
                        ? Theme.of(context).colorScheme.primary
                        : context.synapseColors.onSurfaceVariant),
              ),
            ),
            Expanded(
              child: Text.rich(
                inlineText(
                  spans,
                  _withInk(Theme.of(context).textTheme.bodyMedium, ink),
                ),
              ),
            ),
          ],
        ),
      ),
      MarkdownCodeBlock(:final code) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(SynapseSpacing.md),
        decoration: BoxDecoration(
          color: context.synapseColors.surfaceSoft,
          borderRadius: const BorderRadius.all(
            Radius.circular(SynapseRadius.md),
          ),
        ),
        child: Text(
          code,
          style: _withInk(
            Theme.of(context).textTheme.bodySmall,
            ink,
          )?.copyWith(fontFamily: 'monospace'),
        ),
      ),
      MarkdownImage image => _PositionedImageView(image, builder: imageBuilder),
    };
  }
}

class _PositionedImageView extends StatelessWidget {
  const _PositionedImageView(this.image, {this.builder});

  final MarkdownImage image;

  final MarkdownImageBuilder? builder;

  @override
  Widget build(BuildContext context) {
    final resolved = builder?.call(context, image);
    if (resolved != null) return resolved;
    return InlineNotice(
      message: image.alt.isEmpty
          ? context.l10n.editorImageUnavailable
          : context.l10n.designImageNotAvailable(image.alt),
    );
  }
}

TextStyle? _headingStyle(ThemeData theme, int level) => switch (level) {
  1 => theme.textTheme.headlineSmall,
  2 => theme.textTheme.titleLarge,
  3 => theme.textTheme.titleMedium,
  _ => theme.textTheme.titleSmall,
};

TextStyle? _withInk(TextStyle? style, Color? ink) =>
    ink == null ? style : style?.copyWith(color: ink);

InlineSpan inlineText(List<InlineMarkdownSpan> spans, TextStyle? base) {
  return TextSpan(
    style: base,
    children: [
      for (final span in spans)
        TextSpan(text: span.text, style: _spanStyle(span, base)),
    ],
  );
}

InlineSpan renderedInline(String source, TextStyle? base) =>
    inlineText(const MarkdownParser().parseInline(source), base);

TextStyle? _spanStyle(InlineMarkdownSpan span, TextStyle? base) {
  if (span.code) {
    return base?.copyWith(
      fontFamily: 'monospace',
      color: null,
      backgroundColor: null,
    );
  }
  if (span.strong) return base?.copyWith(fontWeight: FontWeight.w700);
  if (span.emphasis) return base?.copyWith(fontStyle: FontStyle.italic);
  return null;
}
