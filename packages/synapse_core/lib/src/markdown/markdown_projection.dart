library;

import 'markdown.dart';

enum ProjectionOutcome { identical, changed, notRepresentable }

final class Difference {
  Difference(this.at, this.left, this.right);

  final int at;

  final String left;

  final String right;

  @override
  String toString() => '@$at: ${_quote(left)} -> ${_quote(right)}';
}

Difference? diffStrings(String a, String b) {
  if (a == b) return null;
  var index = 0;
  final shortest = a.length < b.length ? a.length : b.length;
  while (index < shortest && a[index] == b[index]) {
    index++;
  }
  const window = 12;
  final left = a.substring(
    index > window ? index - window : 0,
    index + window < a.length ? index + window : a.length,
  );
  final right = b.substring(
    index > window ? index - window : 0,
    index + window < b.length ? index + window : b.length,
  );
  return Difference(index, left, right);
}

String _quote(String value) => "'$value'";

final class ProjectedBlock {
  const ProjectedBlock(this.kind, this.source, {this.layout = 0});

  final String kind;

  final String source;

  final int layout;

  bool get representable => kind != unrepresentable;

  String get text {
    final content = _contentOf(this);
    switch (kind) {
      case 'heading':
        return content.replaceFirst(RegExp(r'^ {0,3}#{1,6}[ \t]+'), '');
      case 'bullet':
        return content.replaceFirst(RegExp(r'^[ \t]*[-*+][ \t]+'), '');
      case 'checklist':
        return checklistMarkerText(content);
      case 'ordered':
        return content.replaceFirst(RegExp(r'^[ \t]*\d{1,9}\.[ \t]+'), '');
      case 'code':
        return _codeBodyOf(source);
      case 'image':
        return source.trim();
      case 'blank':
        return '';
      default:
        return content;
    }
  }

  int? get orderedNumber {
    if (kind != 'ordered') return null;
    final match = RegExp(r'^[ \t]*(\d{1,9})\.[ \t]+').firstMatch(source);
    return match == null ? null : int.parse(match.group(1)!);
  }

  int? get headingLevel {
    if (kind != 'heading') return null;
    final match = RegExp(r'^ {0,3}(#{1,6})[ \t]+').firstMatch(source);
    return match == null ? null : match.group(1)!.length;
  }

  bool? get checked {
    if (kind != 'checklist') return null;
    final match = checklistPattern.firstMatch(source);
    return match == null ? null : match.group(1) != ' ';
  }

  bool get isContent => const {
    'heading',
    'bullet',
    'checklist',
    'ordered',
    'paragraph',
    'code',
    'image',
  }.contains(kind);

  static const String unrepresentable = 'unrepresentable';

  @override
  String toString() => 'ProjectedBlock($kind, ${_quote(source)})';
}

final class MarkdownProjection {
  const MarkdownProjection(this.blocks);

  final List<ProjectedBlock> blocks;

  bool get representable => blocks.every((block) => block.representable);

  List<ProjectedBlock> get unrepresentableBlocks => [
    for (final block in blocks)
      if (!block.representable) block,
  ];

  List<String> get kinds => [for (final block in blocks) block.kind];

  String rebuild({Set<int> dirty = const {}}) {
    final out = StringBuffer();
    for (var index = 0; index < blocks.length; index++) {
      final block = blocks[index];
      if (!dirty.contains(index)) {
        out.write(block.source);
        continue;
      }
      out.write(_normalise(block));
    }
    return out.toString();
  }

  String rebuildNormalising() => rebuild(
    dirty: {
      for (var index = 0; index < blocks.length; index++)
        if (blocks[index].isContent) index,
    },
  );

  ProjectionOutcome outcomeOf(String source) {
    if (!representable) return ProjectionOutcome.notRepresentable;
    return rebuild() == source
        ? ProjectionOutcome.identical
        : ProjectionOutcome.changed;
  }

  static MarkdownProjection of(String source) =>
      MarkdownProjection(const <ProjectedBlock>[]).project(source);

  MarkdownProjection project(String source) {
    final blocks = <ProjectedBlock>[];
    final lines = _splitPreservingEndings(source);
    var index = 0;

    while (index < lines.length) {
      final line = lines[index];
      final text = line.text;

      if (text.trim().isEmpty) {
        if (blocks.isEmpty) {
          blocks.add(ProjectedBlock('blank', line.raw));
        } else {
          final previous = blocks.removeLast();
          blocks.add(
            ProjectedBlock(
              previous.kind,
              previous.source + line.raw,
              layout: previous.layout == 0
                  ? previous.source.length
                  : previous.layout,
            ),
          );
        }
        index++;
        continue;
      }

      if (_isFence(text)) {
        final start = index;
        index++;
        while (index < lines.length && !_isFence(lines[index].text)) {
          index++;
        }
        if (index < lines.length) index++;
        final end = _throughBlankLines(lines, index);
        blocks.add(
          ProjectedBlock(
            'code',
            _slice(lines, start, end),
            layout: _slice(lines, start, index).length,
          ),
        );
        index = end;
        continue;
      }

      if (_isUnrepresentableBlock(text)) {
        blocks.add(_oneLineBlock(ProjectedBlock.unrepresentable, lines, index));
        index = _throughBlankLines(lines, index + 1);
        continue;
      }

      if (_heading.hasMatch(text)) {
        blocks.add(_oneLineBlock('heading', lines, index));
        index = _throughBlankLines(lines, index + 1);
        continue;
      }

      if (_nestedListMarker.hasMatch(text)) {
        blocks.add(_oneLineBlock(ProjectedBlock.unrepresentable, lines, index));
        index = _throughBlankLines(lines, index + 1);
        continue;
      }

      if (_checklist.hasMatch(text)) {
        blocks.add(_oneLineBlock('checklist', lines, index));
        index = _throughBlankLines(lines, index + 1);
        continue;
      }

      if (_bullet.hasMatch(text)) {
        blocks.add(_oneLineBlock('bullet', lines, index));
        index = _throughBlankLines(lines, index + 1);
        continue;
      }

      if (_ordered.hasMatch(text)) {
        blocks.add(_oneLineBlock('ordered', lines, index));
        index = _throughBlankLines(lines, index + 1);
        continue;
      }

      if (attachmentMarkerIn(text) != null) {
        blocks.add(_oneLineBlock('image', lines, index));
        index = _throughBlankLines(lines, index + 1);
        continue;
      }

      final run = <_Line>[];
      while (index < lines.length) {
        final candidate = lines[index];
        if (candidate.text.trim().isEmpty ||
            _isFence(candidate.text) ||
            _heading.hasMatch(candidate.text) ||
            _checklist.hasMatch(candidate.text) ||
            _bullet.hasMatch(candidate.text) ||
            _ordered.hasMatch(candidate.text) ||
            attachmentMarkerIn(candidate.text) != null ||
            _isUnrepresentableBlock(candidate.text)) {
          break;
        }
        run.add(candidate);
        index++;
      }
      final end = _throughBlankLines(lines, index);
      blocks.add(
        ProjectedBlock(
          'paragraph',
          _slice(lines, index - run.length, end),
          layout: _slice(lines, index - run.length, index).length,
        ),
      );
      index = end;
    }

    return MarkdownProjection(blocks);
  }
}

ProjectedBlock _oneLineBlock(String kind, List<_Line> lines, int index) {
  final end = _throughBlankLines(lines, index + 1);
  return ProjectedBlock(
    kind,
    _slice(lines, index, end),
    layout: lines[index].raw.length,
  );
}

String _slice(List<_Line> lines, int start, int end) =>
    lines.sublist(start, end).map((l) => l.raw).join();

int _throughBlankLines(List<_Line> lines, int index) {
  var cursor = index;
  while (cursor < lines.length && lines[cursor].text.trim().isEmpty) {
    cursor++;
  }
  return cursor;
}

final class _Line {
  const _Line(this.text, this.raw);

  final String text;

  final String raw;
}

List<_Line> _splitPreservingEndings(String source) {
  final lines = <_Line>[];
  var start = 0;
  for (var index = 0; index < source.length; index++) {
    if (source[index] == '\n') {
      lines.add(
        _Line(
          source.substring(start, index),
          source.substring(start, index + 1),
        ),
      );
      start = index + 1;
    }
  }
  if (start < source.length) {
    lines.add(_Line(source.substring(start), source.substring(start)));
  }
  return lines;
}

final RegExp _heading = RegExp(r'^ {0,3}#{1,6}[ \t]+\S');

final RegExp _bullet = RegExp(r'^[ \t]*[-*+][ \t]+\S');

final RegExp _checklist = checklistPattern;

final RegExp _ordered = RegExp(r'^[ \t]*\d{1,9}\.[ \t]+\S');

bool _isFence(String line) => line.trimLeft().startsWith('```');

bool _isUnrepresentableBlock(String line) {
  final trimmed = line.trimLeft();
  if (trimmed.isEmpty) return false;

  if (attachmentMarkerIn(line) != null) return false;
  if (trimmed.startsWith('>')) return true;
  if (_thematicBreak.hasMatch(trimmed)) return true;
  if (trimmed.startsWith('|') && trimmed.endsWith('|')) return true;
  if (_nestedListMarker.hasMatch(line)) return true;
  return unroutedInlineIn(line).isNotEmpty;
}

final RegExp _thematicBreak = RegExp(
  r'^(?:\*\s*){3,}$|^(?:-\s*){3,}$|^(?:_\s*){3,}$',
);

final RegExp _nestedListMarker = RegExp(
  r'^[ \t]+(?:[-*+][ \t]+|\d{1,9}\.[ \t]+)\S',
);

const List<String> unroutedInline = ['__', '![', '](', '~~'];

final RegExp _htmlTag = RegExp(r'<[/!?]?[A-Za-z][^>]*>|<!--');

List<String> unroutedInlineIn(String source) {
  final masked = _maskLiterals(source);
  final found = <String>[
    for (final marker in unroutedInline)
      if (masked.contains(marker)) marker,
  ];
  if (_htmlTag.hasMatch(masked)) found.add('<html>');
  return found;
}

String _maskLiterals(String source) {
  final masked = source.split('');
  var inCode = false;
  for (var index = 0; index < source.length; index++) {
    if (source[index] == '`') {
      inCode = !inCode;
      masked[index] = ' ';
      continue;
    }
    if (inCode) masked[index] = ' ';
  }
  for (final span in attachmentMarkerSpans(source)) {
    for (var index = span.start; index < span.end; index++) {
      masked[index] = ' ';
    }
  }
  return masked.join();
}

List<String> suspiciousSpansIn(String source) => unroutedInlineIn(source);

String _normalise(ProjectedBlock block) {
  final split = _contentEnd(block);
  if (split == 0) return block.source;
  final content = block.source.substring(0, split);
  final separators = block.source.substring(split);
  final body = content.endsWith('\n')
      ? content.substring(0, content.length - 1)
      : content;
  return '${_normaliseOne(block, content, body)}$separators';
}

int _contentEnd(ProjectedBlock block) {
  if (block.layout > 0 && block.layout <= block.source.length) {
    return block.layout;
  }
  return 0;
}

String _contentOf(ProjectedBlock block) {
  final end = _contentEnd(block);
  final content = end == 0 ? block.source : block.source.substring(0, end);
  return content.endsWith('\n')
      ? content.substring(0, content.length - 1)
      : content;
}

String _codeBodyOf(String source) {
  final lines = _splitPreservingEndings(source);
  var index = 0;
  if (lines.isNotEmpty && _isFence(lines.first.text)) index = 1;
  final body = <String>[];
  while (index < lines.length && !_isFence(lines[index].text)) {
    body.add(
      lines[index].raw.endsWith('\n')
          ? lines[index].raw.substring(0, lines[index].raw.length - 1)
          : lines[index].raw,
    );
    index++;
  }
  return body.join('\n');
}

String _normaliseOne(ProjectedBlock block, String content, String body) {
  final endsWithNewline = content.endsWith('\n');
  final terminator = endsWithNewline ? '\n' : '';
  switch (block.kind) {
    case 'heading':
      final match = RegExp(r'^ {0,3}(#{1,6})[ \t]+(.*)$').firstMatch(body);
      if (match == null) return content;
      final text = match
          .group(2)!
          .replaceFirst(RegExp(r'\s*#+\s*$'), '')
          .trim();
      return '${match.group(1)} $text$terminator';
    case 'bullet':
      final match = RegExp(r'^[ \t]*[-*+][ \t]+(.*)$').firstMatch(body);
      return match == null ? content : '- ${match.group(1)!.trim()}$terminator';
    case 'checklist':
      final match = checklistPattern.firstMatch(body);
      if (match == null) return content;
      final box = block.checked == true
          ? checklistCheckedMarker
          : checklistUncheckedMarker;
      return '- $box ${match.group(2)?.trim() ?? ''}$terminator';
    case 'ordered':
      final match = RegExp(r'^[ \t]*(\d{1,9})\.[ \t]+(.*)$').firstMatch(body);
      return match == null
          ? content
          : '${match.group(1)}. ${match.group(2)!.trim()}$terminator';
    case 'code':
      return _normaliseCode(content);
    case 'image':
      return content;
    case 'paragraph':
      if (body.trim().isEmpty) return content;
      final joined = body.split('\n').map((l) => l.trim()).join(' ');
      return '$joined$terminator';
    default:
      return content;
  }
}

String _normaliseCode(String source) {
  final lines = _splitPreservingEndings(source);
  var index = 0;
  final info = <String>[];
  if (lines.isNotEmpty && _isFence(lines.first.text)) {
    info.add(lines.first.text.trimLeft().substring(3).trim());
    index = 1;
  }
  final body = <String>[];
  while (index < lines.length && !_isFence(lines[index].text)) {
    body.add(
      lines[index].raw.endsWith('\n')
          ? lines[index].raw.substring(0, lines[index].raw.length - 1)
          : lines[index].raw,
    );
    index++;
  }
  return '```${info.join()}\n${body.join('\n')}\n```\n';
}
