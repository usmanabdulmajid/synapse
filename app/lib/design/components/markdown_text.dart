library;

import 'package:flutter/material.dart';
import 'package:synapse_core/synapse_core.dart';

import 'markdown_view.dart';

class MarkdownText extends StatelessWidget {
  const MarkdownText(this.source, {this.style, this.maxLines, super.key});

  final String source;

  final TextStyle? style;

  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final maxLines = this.maxLines;
    if (!containsInlineMarkup(source)) {
      return Text(source, style: style, maxLines: maxLines);
    }
    final spans = const MarkdownParser().parseInline(source);
    return Text.rich(inlineText(spans, style), maxLines: maxLines);
  }
}
