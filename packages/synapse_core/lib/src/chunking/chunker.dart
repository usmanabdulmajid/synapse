library;

import 'dart:math' as math;

import '../markdown/markdown.dart';

class TextChunk {
  const TextChunk({
    required this.index,
    required this.text,
    required this.start,
    required this.end,
  });

  final int index;

  final String text;

  final int start;

  final int end;

  int get length => end - start;

  @override
  String toString() => 'TextChunk(#$index, $start..$end, $length chars)';

  @override
  bool operator ==(Object other) =>
      other is TextChunk &&
      other.index == index &&
      other.start == start &&
      other.end == end &&
      other.text == text;

  @override
  int get hashCode => Object.hash(index, start, end, text);
}

class ChunkingConfig {
  const ChunkingConfig({
    this.targetChars = 1200,
    this.maxChars = 2000,
    this.overlapChars = 200,
  }) : assert(targetChars > 0, 'targetChars must be positive'),
       assert(maxChars >= targetChars, 'maxChars must be >= targetChars'),
       assert(overlapChars >= 0, 'overlapChars must not be negative'),
       assert(overlapChars < targetChars, 'overlapChars must be < targetChars');

  final int targetChars;

  final int maxChars;

  final int overlapChars;
}

class TextChunker {
  const TextChunker([this.config = const ChunkingConfig()]);

  final ChunkingConfig config;

  List<TextChunk> chunk(String text) {
    final units = _units(text);
    if (units.isEmpty) return const <TextChunk>[];

    final chunks = <TextChunk>[];
    var cursor = 0;
    while (cursor < units.length) {
      final start = units[cursor].start;
      var end = units[cursor].end;
      var next = cursor + 1;

      while (next < units.length &&
          units[next].end - start <= config.maxChars) {
        end = units[next].end;
        next++;
        if (end - start >= config.targetChars) break;
      }

      final indexed = maskedForIndexing(text.substring(start, end));

      if (indexed.trim().isNotEmpty) {
        chunks.add(
          TextChunk(
            index: chunks.length,
            text: indexed,
            start: start,
            end: end,
          ),
        );
      }

      if (next >= units.length) break;
      cursor = _rewindForOverlap(units, from: cursor, to: next, chunkEnd: end);
    }
    return chunks;
  }

  int _rewindForOverlap(
    List<_Span> units, {
    required int from,
    required int to,
    required int chunkEnd,
  }) {
    var cursor = to;
    while (cursor > from + 1) {
      final candidate = units[cursor - 1];
      if (chunkEnd - candidate.start > config.overlapChars) break;
      cursor--;
    }
    return cursor;
  }

  List<_Span> _units(String text) {
    final sentences = <_Span>[];
    var start = 0;

    for (var i = 0; i < text.length; i++) {
      final code = text.codeUnitAt(i);
      final isTerminator = code == 0x2E || code == 0x21 || code == 0x3F;
      final isParagraphBreak =
          code == 0x0A && i + 1 < text.length && text.codeUnitAt(i + 1) == 0x0A;
      if (!isTerminator && !isParagraphBreak) continue;

      final end = isParagraphBreak ? i + 2 : i + 1;
      _addSpan(sentences, text, start, end);
      start = end;
    }
    _addSpan(sentences, text, start, text.length);

    final step = math.max(1, config.maxChars - config.overlapChars);
    final bounded = <_Span>[];
    for (final span in sentences) {
      if (span.length <= config.maxChars) {
        bounded.add(span);
        continue;
      }
      var position = span.start;
      while (position < span.end) {
        var end = math.min(position + config.maxChars, span.end);
        if (end < span.end && _splitsSurrogateAt(text, end)) end--;
        if (end <= position) end = math.min(position + 2, span.end);
        bounded.add(_Span(position, end));
        if (end >= span.end) break;

        var next = math.min(position + step, end);
        if (_splitsSurrogateAt(text, next)) next++;
        position = next > position ? next : end;
      }
    }
    return bounded;
  }

  static bool _splitsSurrogateAt(String text, int offset) {
    if (offset <= 0 || offset >= text.length) return false;
    final before = text.codeUnitAt(offset - 1);
    final at = text.codeUnitAt(offset);
    return before >= 0xD800 && before <= 0xDBFF && at >= 0xDC00 && at <= 0xDFFF;
  }

  void _addSpan(List<_Span> spans, String text, int start, int end) {
    var from = start;
    var to = end;
    while (from < to && _isWhitespace(text.codeUnitAt(from))) {
      from++;
    }
    while (to > from && _isWhitespace(text.codeUnitAt(to - 1))) {
      to--;
    }
    if (to > from) spans.add(_Span(from, to));
  }

  static bool _isWhitespace(int code) =>
      code == 0x20 ||
      code == 0x09 ||
      code == 0x0A ||
      code == 0x0D ||
      code == 0x0B ||
      code == 0x0C;
}

class _Span {
  const _Span(this.start, this.end);

  final int start;
  final int end;

  int get length => end - start;
}
