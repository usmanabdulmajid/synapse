library;

import 'markdown.dart';

final class NotePreview {
  const NotePreview(this.blocks, {required this.omitted});

  static const NotePreview empty = NotePreview(
    <PreviewBlock>[],
    omitted: false,
  );

  static NotePreview of(String body, {int maxListItems = 4}) {
    final blocks = <MarkdownBlock>[
      for (final block in const MarkdownParser().parse(body))
        if (_showsSomething(block)) block,
    ];
    if (blocks.isEmpty) return empty;

    final previewBlocks = <PreviewBlock>[];
    var omitted = false;

    int keptCount(int length) {
      if (maxListItems <= 0) return 0;
      return length < maxListItems ? length : maxListItems;
    }

    var index = 0;
    while (index < blocks.length) {
      final block = blocks[index];
      switch (block) {
        case MarkdownParagraph(:final spans):
          previewBlocks.add(PreviewText(spans));
          index++;
        case MarkdownHeading(:final level, :final spans):
          previewBlocks.add(
            PreviewText(spans, heading: true, headingLevel: level),
          );
          index++;
        case MarkdownCodeBlock(:final code):
          previewBlocks.add(
            PreviewText([InlineMarkdownSpan(code, code: true)]),
          );
          index++;
        case MarkdownImage(:final alt, :final attachmentId):
          previewBlocks.add(PreviewImage(alt, attachmentId));
          index++;
        case MarkdownListItem():
          final ordered = block.ordered;
          final run = <MarkdownListItem>[];
          while (index < blocks.length) {
            final candidate = blocks[index];
            if (candidate is! MarkdownListItem ||
                candidate.ordered != ordered) {
              break;
            }
            run.add(candidate);
            index++;
          }
          final keep = keptCount(run.length);
          final truncated = run.length > keep;
          if (truncated) omitted = true;

          var previousOrdinal = run.first.ordinal;
          for (var itemIndex = 0; itemIndex < keep; itemIndex++) {
            final item = run[itemIndex];
            final ordinal = ordered
                ? item.ordinal ?? (previousOrdinal ?? 0) + 1
                : null;
            previousOrdinal = ordinal;
            previewBlocks.add(
              PreviewList(
                item.spans,
                ordered: ordered,
                ordinal: ordinal,
                omittedAfter: truncated && itemIndex == keep - 1,
              ),
            );
          }
        case MarkdownChecklistItem():
          final run = <MarkdownChecklistItem>[];
          while (index < blocks.length) {
            final candidate = blocks[index];
            if (candidate is! MarkdownChecklistItem) break;
            run.add(candidate);
            index++;
          }
          final keep = keptCount(run.length);
          final truncated = run.length > keep;
          if (truncated) omitted = true;
          for (var itemIndex = 0; itemIndex < keep; itemIndex++) {
            final item = run[itemIndex];
            previewBlocks.add(
              PreviewChecklist(
                item.spans,
                checked: item.checked,
                omittedAfter: truncated && itemIndex == keep - 1,
              ),
            );
          }
      }
    }

    if (previewBlocks.isEmpty) return empty;
    return NotePreview(List.unmodifiable(previewBlocks), omitted: omitted);
  }

  final List<PreviewBlock> blocks;

  final bool omitted;
}

bool _showsSomething(MarkdownBlock block) => switch (block) {
  MarkdownImage() => true,
  MarkdownParagraph(:final spans) => _hasWords(spans),
  MarkdownHeading(:final spans) => _hasWords(spans),
  MarkdownListItem(:final spans) => _hasWords(spans),
  MarkdownChecklistItem(:final spans) => _hasWords(spans),
  MarkdownCodeBlock(:final code) => code.trim().isNotEmpty,
};

bool _hasWords(List<InlineMarkdownSpan> spans) =>
    spans.any((span) => span.text.trim().isNotEmpty);

sealed class PreviewBlock {
  const PreviewBlock();
}

final class PreviewText extends PreviewBlock {
  const PreviewText(this.spans, {this.heading = false, this.headingLevel = 0});

  final List<InlineMarkdownSpan> spans;

  final bool heading;

  final int headingLevel;
}

final class PreviewList extends PreviewBlock {
  const PreviewList(
    this.spans, {
    required this.ordered,
    this.ordinal,
    this.omittedAfter = false,
  });

  final List<InlineMarkdownSpan> spans;

  final bool ordered;

  final int? ordinal;

  final bool omittedAfter;
}

final class PreviewChecklist extends PreviewBlock {
  const PreviewChecklist(
    this.spans, {
    required this.checked,
    this.omittedAfter = false,
  });

  final List<InlineMarkdownSpan> spans;

  final bool checked;

  final bool omittedAfter;
}

final class PreviewImage extends PreviewBlock {
  const PreviewImage(this.alt, this.attachmentId);

  final String alt;

  final String attachmentId;
}
