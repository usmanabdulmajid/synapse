library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens/color_tokens.dart';

class MarkedText extends StatelessWidget {
  const MarkedText(
    this.source, {
    this.marks = const <TextRange>[],
    this.style,
    this.markedStyle,
    this.maxLines,
    this.overflow,
    super.key,
  });

  final String source;

  final List<TextRange> marks;

  final TextStyle? style;

  final TextStyle? markedStyle;

  final int? maxLines;

  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final colors = context.synapseColors;
    final base = style ?? DefaultTextStyle.of(context).style;
    final marked =
        markedStyle ??
        base.copyWith(
          color: colors.onPrimaryContainer,
          backgroundColor: colors.primaryContainer,
          fontWeight: FontWeight.w600,
        );

    return Text.rich(
      TextSpan(children: _runs(marked)),
      style: base,
      maxLines: maxLines,
      overflow: overflow,
    );
  }

  List<InlineSpan> _runs(TextStyle marked) {
    final ranges = <TextRange>[];
    for (final mark in marks) {
      final start = math.max(0, math.min(source.length, mark.start));
      final end = math.max(0, math.min(source.length, mark.end));
      if (end > start) ranges.add(TextRange(start: start, end: end));
    }
    if (ranges.isEmpty) return <InlineSpan>[TextSpan(text: source)];
    ranges.sort((a, b) => a.start.compareTo(b.start));

    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final range in ranges) {
      if (range.end <= cursor) continue;
      final start = math.max(range.start, cursor);
      if (start > cursor) {
        spans.add(TextSpan(text: source.substring(cursor, start)));
      }
      spans.add(
        TextSpan(text: source.substring(start, range.end), style: marked),
      );
      cursor = range.end;
    }
    if (cursor < source.length) {
      spans.add(TextSpan(text: source.substring(cursor)));
    }
    return spans;
  }
}
