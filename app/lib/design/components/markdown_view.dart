library;

import 'package:flutter/material.dart';
import 'package:synapse_core/synapse_core.dart';

import '../tokens/color_tokens.dart';
import '../tokens/scales.dart';

Widget? renderedBody(String source) {
  if (!containsMarkup(source)) return null;
  return MarkdownView(source);
}

class MarkdownView extends StatelessWidget {
  const MarkdownView(this.source, {super.key});

  final String source;

  @override
  Widget build(BuildContext context) {
    final List<MarkdownBlock> blocks;
    try {
      blocks = const MarkdownParser().parse(source);
    } on Object {
      return Text(source);
    }
    if (blocks.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < blocks.length; index++) ...[
          if (index > 0) const SizedBox(height: SynapseSpacing.md),
          _MarkdownBlockView(blocks[index]),
        ],
      ],
    );
  }
}

class _MarkdownBlockView extends StatelessWidget {
  const _MarkdownBlockView(this.block);

  final MarkdownBlock block;

  @override
  Widget build(BuildContext context) {
    return switch (block) {
      MarkdownHeading(:final level, :final spans) => Text.rich(
        inlineText(spans, _headingStyle(Theme.of(context), level)),
      ),
      MarkdownParagraph(:final spans) => Text.rich(
        inlineText(spans, Theme.of(context).textTheme.bodyMedium),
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
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            Expanded(
              child: Text.rich(
                inlineText(spans, Theme.of(context).textTheme.bodyMedium),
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
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(fontFamily: 'monospace'),
        ),
      ),
    };
  }
}

TextStyle? _headingStyle(ThemeData theme, int level) => switch (level) {
  1 => theme.textTheme.headlineSmall,
  2 => theme.textTheme.titleLarge,
  3 => theme.textTheme.titleMedium,
  _ => theme.textTheme.titleSmall,
};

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
