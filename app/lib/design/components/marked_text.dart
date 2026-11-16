library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens/color_tokens.dart';

class MarkedText extends StatelessWidget {
  const MarkedText(
    this.source, {
    this.marks = const <TextRange>[],
    this.replacements = const <MarkedTextReplacement>[],
    this.style,
    this.markedStyle,
    this.maxLines,
    this.overflow,
    super.key,
  });

  final String source;

  final List<TextRange> marks;

  final List<MarkedTextReplacement> replacements;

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
    final replacements = _clampedReplacements();
    if (replacements.isEmpty) return _markedRuns(source, 0, marked);

    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final replacement in replacements) {
      if (replacement.range.start > cursor) {
        spans.addAll(
          _markedRuns(
            source.substring(cursor, replacement.range.start),
            cursor,
            marked,
          ),
        );
      }
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: replacement.child,
        ),
      );
      cursor = replacement.range.end;
    }
    if (cursor < source.length) {
      spans.addAll(_markedRuns(source.substring(cursor), cursor, marked));
    }
    return spans;
  }

  List<MarkedTextReplacement> _clampedReplacements() {
    if (replacements.isEmpty) return const <MarkedTextReplacement>[];
    final clamped = <MarkedTextReplacement>[];
    for (final replacement in replacements) {
      final start = math.max(
        0,
        math.min(source.length, replacement.range.start),
      );
      final end = math.max(0, math.min(source.length, replacement.range.end));
      if (end <= start) continue;
      clamped.add(
        start == replacement.range.start && end == replacement.range.end
            ? replacement
            : MarkedTextReplacement(
                range: TextRange(start: start, end: end),
                child: replacement.child,
              ),
      );
    }
    clamped.sort((a, b) => a.range.start.compareTo(b.range.start));

    final kept = <MarkedTextReplacement>[];
    var end = 0;
    for (final replacement in clamped) {
      if (replacement.range.start < end) continue;
      kept.add(replacement);
      end = replacement.range.end;
    }
    return kept;
  }

  List<InlineSpan> _markedRuns(String text, int offset, TextStyle marked) {
    final ranges = <TextRange>[];
    for (final mark in marks) {
      final start = math.max(
        offset,
        math.min(offset + text.length, mark.start),
      );
      final end = math.max(offset, math.min(offset + text.length, mark.end));
      if (end > start) {
        ranges.add(TextRange(start: start - offset, end: end - offset));
      }
    }
    if (ranges.isEmpty) return <InlineSpan>[TextSpan(text: text)];
    ranges.sort((a, b) => a.start.compareTo(b.start));

    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final range in ranges) {
      if (range.end <= cursor) continue;
      final start = math.max(range.start, cursor);
      if (start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, start)));
      }
      spans.add(
        TextSpan(text: text.substring(start, range.end), style: marked),
      );
      cursor = range.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    return spans;
  }
}

@immutable
final class MarkedTextReplacement {
  const MarkedTextReplacement({required this.range, required this.child});

  final TextRange range;

  final Widget child;
}
