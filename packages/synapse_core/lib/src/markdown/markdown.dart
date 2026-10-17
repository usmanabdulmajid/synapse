library;

final class InlineMarkdownSpan {
  const InlineMarkdownSpan(
    this.text, {
    this.strong = false,
    this.emphasis = false,
    this.code = false,
  });

  final String text;

  final bool strong;

  final bool emphasis;

  final bool code;

  @override
  bool operator ==(Object other) =>
      other is InlineMarkdownSpan &&
      other.text == text &&
      other.strong == strong &&
      other.emphasis == emphasis &&
      other.code == code;

  @override
  int get hashCode => Object.hash(text, strong, emphasis, code);

  @override
  String toString() {
    final marks = [
      if (strong) 'strong',
      if (emphasis) 'emphasis',
      if (code) 'code',
    ];
    return marks.isEmpty
        ? 'InlineMarkdownSpan(${_quoted(text)})'
        : 'InlineMarkdownSpan(${_quoted(text)}, ${marks.join('+')})';
  }
}

sealed class MarkdownBlock {
  const MarkdownBlock();
}

final class MarkdownHeading extends MarkdownBlock {
  const MarkdownHeading(this.level, this.spans);

  final int level;

  final List<InlineMarkdownSpan> spans;

  @override
  bool operator ==(Object other) =>
      other is MarkdownHeading &&
      other.level == level &&
      _sameSpans(other.spans, spans);

  @override
  int get hashCode => Object.hash(level, Object.hashAll(spans));

  @override
  String toString() => 'MarkdownHeading($level, $spans)';
}

final class MarkdownParagraph extends MarkdownBlock {
  const MarkdownParagraph(this.spans);

  final List<InlineMarkdownSpan> spans;

  @override
  bool operator ==(Object other) =>
      other is MarkdownParagraph && _sameSpans(other.spans, spans);

  @override
  int get hashCode => Object.hashAll(spans);

  @override
  String toString() => 'MarkdownParagraph($spans)';
}

final class MarkdownListItem extends MarkdownBlock {
  const MarkdownListItem(this.spans, {required this.ordered, this.ordinal});

  final List<InlineMarkdownSpan> spans;

  final bool ordered;

  final int? ordinal;

  @override
  bool operator ==(Object other) =>
      other is MarkdownListItem &&
      other.ordered == ordered &&
      other.ordinal == ordinal &&
      _sameSpans(other.spans, spans);

  @override
  int get hashCode => Object.hash(ordered, ordinal, Object.hashAll(spans));

  @override
  String toString() =>
      'MarkdownListItem($spans, ordered: $ordered, ordinal: $ordinal)';
}

final class MarkdownChecklistItem extends MarkdownBlock {
  const MarkdownChecklistItem(this.spans, {required this.checked});

  final List<InlineMarkdownSpan> spans;

  final bool checked;

  @override
  bool operator ==(Object other) =>
      other is MarkdownChecklistItem &&
      other.checked == checked &&
      _sameSpans(other.spans, spans);

  @override
  int get hashCode => Object.hash(checked, Object.hashAll(spans));

  @override
  String toString() => 'MarkdownChecklistItem($spans, checked: $checked)';
}

final class MarkdownCodeBlock extends MarkdownBlock {
  const MarkdownCodeBlock(this.code);

  final String code;

  @override
  bool operator ==(Object other) =>
      other is MarkdownCodeBlock && other.code == code;

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() => 'MarkdownCodeBlock(${_quoted(code)})';
}

final class MarkdownImage extends MarkdownBlock {
  const MarkdownImage(this.alt, this.attachmentId);

  final String alt;

  final String attachmentId;

  @override
  bool operator ==(Object other) =>
      other is MarkdownImage &&
      other.alt == alt &&
      other.attachmentId == attachmentId;

  @override
  int get hashCode => Object.hash(alt, attachmentId);

  @override
  String toString() => 'MarkdownImage(${_quoted(alt)}, $attachmentId)';
}

final class AttachmentMarkerSpan {
  const AttachmentMarkerSpan({
    required this.image,
    required this.start,
    required this.end,
  });

  final MarkdownImage image;

  final int start;

  final int end;

  @override
  bool operator ==(Object other) =>
      other is AttachmentMarkerSpan &&
      other.image == image &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(image, start, end);

  @override
  String toString() =>
      'AttachmentMarkerSpan($start..$end, ${image.attachmentId})';
}

MarkdownImage? attachmentMarkerIn(String line) {
  final match = _attachmentMarkerPattern.firstMatch(line.trim());
  if (match == null) return null;

  if (match.start != 0 || match.end != line.trim().length) return null;
  return MarkdownImage(match.group(1)!, match.group(2)!);
}

List<AttachmentMarkerSpan> attachmentMarkerSpans(String source) {
  final spans = <AttachmentMarkerSpan>[];
  for (final match in _attachmentMarkerPattern.allMatches(source)) {
    spans.add(
      AttachmentMarkerSpan(
        image: MarkdownImage(match.group(1)!, match.group(2)!),
        start: match.start,
        end: match.end,
      ),
    );
  }
  return spans;
}

String withoutAttachmentMarkers(String source) {
  final spans = attachmentMarkerSpans(source);
  if (spans.isEmpty) return source;
  final buffer = StringBuffer();
  var cursor = 0;
  for (final span in spans) {
    buffer.write(source.substring(cursor, span.start));
    cursor = span.end;
  }
  buffer.write(source.substring(cursor));
  return buffer.toString();
}

String maskedForIndexing(String source) =>
    withoutChecklistMarkers(withoutAttachmentMarkers(source));

const String checklistUncheckedMarker = '[ ]';

const String checklistCheckedMarker = '[x]';

String? checklistMarkerIn(String line) {
  final match = checklistPattern.firstMatch(line);
  if (match == null) return null;
  return match.group(1) == ' '
      ? checklistUncheckedMarker
      : checklistCheckedMarker;
}

List<(int, int)> checklistMarkerSpans(String source) {
  final spans = <(int, int)>[];
  for (final match in checklistPattern.allMatches(source)) {
    final box = _checklistBox.firstMatch(match.group(0)!);
    if (box == null) continue;
    spans.add((match.start + box.start, match.start + box.end));
  }
  return spans;
}

final RegExp _checklistBox = RegExp(r'\[[ xX]\](?:[ \t]+|$)');

String withoutChecklistMarkers(String source) {
  final spans = checklistMarkerSpans(source);
  if (spans.isEmpty) return source;
  final buffer = StringBuffer();
  var cursor = 0;
  for (final (start, end) in spans) {
    if (start < cursor) continue;
    buffer.write(source.substring(cursor, start));
    cursor = end;
  }
  buffer.write(source.substring(cursor));
  return buffer.toString();
}

final RegExp _attachmentMarkerPattern = RegExp(
  r'!\[([^\]]*)\]\(synapse-attachment:([^)\s]+)\)',
);

bool _sameSpans(List<InlineMarkdownSpan> a, List<InlineMarkdownSpan> b) {
  if (a.length != b.length) return false;
  for (var index = 0; index < a.length; index++) {
    if (a[index] != b[index]) return false;
  }
  return true;
}

final class MarkdownParser {
  const MarkdownParser();

  List<MarkdownBlock> parse(String source) {
    try {
      return _parseBlocks(source);
    } on Object {
      return [
        MarkdownParagraph([InlineMarkdownSpan(source)]),
      ];
    }
  }

  List<MarkdownBlock> _parseBlocks(String source) {
    final blocks = <MarkdownBlock>[];
    final lines = source.split('\n');
    var index = 0;

    while (index < lines.length) {
      final line = lines[index];
      final trimmed = line.trim();

      if (trimmed.isEmpty) {
        index++;
        continue;
      }

      if (_isFence(line)) {
        index++;
        final code = <String>[];
        while (index < lines.length && !_isFence(lines[index])) {
          code.add(lines[index]);
          index++;
        }

        if (index < lines.length) index++;
        blocks.add(MarkdownCodeBlock(code.join('\n')));
        continue;
      }

      final heading = _heading(line);
      if (heading != null) {
        blocks.add(heading);
        index++;
        continue;
      }

      final listItem = _listItem(line);
      if (listItem != null) {
        blocks.add(listItem);
        index++;
        continue;
      }

      final image = attachmentMarkerIn(line);
      if (image != null) {
        blocks.add(image);
        index++;
        continue;
      }

      final run = <String>[];
      while (index < lines.length) {
        final candidate = lines[index];
        if (candidate.trim().isEmpty ||
            _isFence(candidate) ||
            _heading(candidate) != null ||
            _listItem(candidate) != null ||
            attachmentMarkerIn(candidate) != null) {
          break;
        }
        run.add(candidate.trim());
        index++;
      }
      blocks.add(MarkdownParagraph(parseInline(run.join(' '))));
    }

    return blocks;
  }

  List<InlineMarkdownSpan> parseInline(String text) {
    final spans = <InlineMarkdownSpan>[];
    final buffer = StringBuffer();
    var index = 0;

    void flush() {
      final value = buffer.toString();
      buffer.clear();
      if (value.isEmpty) return;
      spans.add(InlineMarkdownSpan(value));
    }

    while (index < text.length) {
      final char = text[index];

      if (char == '\\' &&
          index + 1 < text.length &&
          _escapable.contains(text[index + 1])) {
        buffer.write(text[index + 1]);
        index += 2;
        continue;
      }

      final marker = _startsMarker(text, index);
      if (marker != null) {
        flush();
        if (marker.startsWith('`') || marker.startsWith(r'\')) {
          spans.add(_literalSpan(marker));
        } else {
          spans.add(_emphasisSpan(marker));
        }
        index += marker.length;
        continue;
      }

      buffer.write(char);
      index++;
    }

    flush();
    return spans;
  }

  InlineMarkdownSpan _literalSpan(String marker) {
    if (marker.startsWith('`')) {
      return InlineMarkdownSpan(
        marker.substring(1, marker.length - 1),
        code: true,
      );
    }

    return InlineMarkdownSpan(marker.substring(1));
  }

  InlineMarkdownSpan _emphasisSpan(String marker) {
    final bool strong;
    final bool emphasis;
    final String inner;
    if (marker.startsWith('***')) {
      strong = true;
      emphasis = true;
      inner = marker.substring(3, marker.length - 3);
    } else if (marker.startsWith('**')) {
      strong = true;
      emphasis = false;
      inner = marker.substring(2, marker.length - 2);
    } else {
      strong = false;
      emphasis = true;
      inner = marker.substring(1, marker.length - 1);
    }
    final nested = parseInline(inner);
    if (nested.length == 1) {
      final only = nested.single;
      if (only.strong || only.emphasis || only.code) {
        return InlineMarkdownSpan(
          only.text,
          strong: strong || only.strong,
          emphasis: emphasis || only.emphasis,
          code: only.code,
        );
      }
    }
    return InlineMarkdownSpan(inner, strong: strong, emphasis: emphasis);
  }

  bool _isFence(String line) => line.trimLeft().startsWith('```');

  MarkdownHeading? _heading(String line) {
    final match = _headingPattern.firstMatch(line);
    if (match == null) return null;

    final body = match.group(2)!.replaceFirst(RegExp(r'\s*#+\s*$'), '').trim();
    return MarkdownHeading(match.group(1)!.length, parseInline(body));
  }

  MarkdownBlock? _listItem(String line) {
    final checklist = checklistPattern.firstMatch(line);
    if (checklist != null) {
      final body = checklist.group(2) ?? '';
      return MarkdownChecklistItem(
        parseInline(body.trim()),
        checked: checklist.group(1) != ' ',
      );
    }
    final bullet = _bulletPattern.firstMatch(line);
    if (bullet != null) {
      return MarkdownListItem(
        parseInline(bullet.group(1)!.trim()),
        ordered: false,
      );
    }
    final numbered = _numberedPattern.firstMatch(line);
    if (numbered != null) {
      return MarkdownListItem(
        parseInline(numbered.group(2)!.trim()),
        ordered: true,
        ordinal: int.parse(numbered.group(1)!),
      );
    }
    return null;
  }
}

bool containsMarkup(String source) =>
    containsInlineMarkup(source) || _hasBlock(source);

bool containsInlineMarkup(String source) {
  for (final line in source.split('\n')) {
    if (line.trimLeft().startsWith('```')) continue;
    for (var index = 0; index < line.length; index++) {
      if (_startsMarker(line, index) != null) return true;
    }
  }
  return false;
}

bool _hasBlock(String source) {
  for (final line in source.split('\n')) {
    if (line.trimLeft().startsWith('```')) return true;
    if (attachmentMarkerIn(line) != null) return true;
    if (_headingPattern.hasMatch(line)) return true;
    if (_bulletPattern.hasMatch(line) ||
        _numberedPattern.hasMatch(line) ||
        checklistPattern.hasMatch(line)) {
      return true;
    }
  }
  return false;
}

String? _startsMarker(String line, int index) {
  final char = line[index];
  if (char == r'\') {
    if (index + 1 < line.length && _escapable.contains(line[index + 1])) {
      return line.substring(index, index + 2);
    }
    return null;
  }
  if (char == '`') {
    final close = line.indexOf('`', index + 1);
    return close == -1 ? null : line.substring(index, close + 1);
  }
  if (char == '*') {
    if (line.startsWith('***', index)) {
      final close = line.indexOf('***', index + 3);

      if (close != -1 && close > index + 3) {
        return line.substring(index, close + 3);
      }
      return null;
    }
    if (line.startsWith('**', index)) {
      final close = line.indexOf('**', index + 2);

      if (close == -1 || close == index + 2) return null;
      return line.substring(index, close + 2);
    }
    final close = line.indexOf('*', index + 1);

    if (close <= index + 1) return null;
    return line.substring(index, close + 1);
  }
  return null;
}

final RegExp _headingPattern = RegExp(r'^(#{1,6})[ \t]+(\S.*)$');

final RegExp _bulletPattern = RegExp(r'^[ \t]*[-*+][ \t]+(\S.*)$');

final RegExp checklistPattern = RegExp(
  r'^[ \t]*[-*+][ \t]+\[([ xX])\](?=[ \t]|$)[ \t]*(\S.*)?$',
  multiLine: true,
);

String checklistMarkerText(String text) =>
    text.replaceFirst(_checklistMarker, '');

final RegExp _checklistMarker = RegExp(
  r'^[ \t]*[-*+][ \t]+\[[ xX]\](?=[ \t]|$)[ \t]*',
  multiLine: true,
);

final RegExp _numberedPattern = RegExp(r'^[ \t]*(\d{1,9})\.[ \t]+(\S.*)$');

const Set<String> _escapable = {
  '\\',
  '*',
  '_',
  '`',
  '#',
  '-',
  '+',
  '.',
  '!',
  '[',
  ']',
  '(',
  ')',
  '>',
};

String _quoted(String value) => "'$value'";
