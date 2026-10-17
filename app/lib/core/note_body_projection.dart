library;

import 'package:flutter/widgets.dart' show TextSelection;
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_quill/quill_delta.dart' show Delta;
import 'package:synapse_core/synapse_core.dart';

final MarkdownParser _inlineParser = const MarkdownParser();

sealed class EditorBody {
  EditorBody();

  void dispose() {}

  static EditorBody open(String source) {
    final outcome = MarkdownProjection.of(source).outcomeOf(source);
    if (outcome == ProjectionOutcome.notRepresentable) {
      return PlainTextBody();
    }
    final blocks = MarkdownProjection.of(source).blocks;
    for (final block in blocks) {
      if (!_blockKinds.contains(block.kind) &&
          block.kind != ProjectedBlock.unrepresentable) {
        return PlainTextBody();
      }
    }
    try {
      return RichTextBody.fromSource(source);
    } on Object {
      return PlainTextBody();
    }
  }

  static const Set<String> _blockKinds = {
    'blank',
    'heading',
    'bullet',
    'checklist',
    'ordered',
    'paragraph',
    'image',
  };
}

final class PlainTextBody extends EditorBody {
  PlainTextBody();
}

final class RichTextBody extends EditorBody {
  RichTextBody._(this._projection, this._blocks, this.controller);

  final MarkdownProjection _projection;

  final List<String> _blocks;

  String get source => _projection.rebuild();

  final quill.QuillController controller;

  String documentAsMarkdown() {
    var ordered = 0;
    final texts = <String>[];
    for (final line in documentLines(controller.document)) {
      final kind = listKindOf(line);
      final checked = listCheckedOf(line);
      final marker = checked != null
          ? _checklistPrefix(checked)
          : switch (kind) {
              'bullet' => '- ',
              'ordered' => '${++ordered}. ',
              _ => null,
            };
      if (marker == null) ordered = 0;
      final text = _documentLineAsMarkdown(line);
      texts.add(marker == null ? text : '$marker$text');
    }

    final terminator = texts.isNotEmpty && !texts.last.endsWith('\n')
        ? '\n'
        : '';
    return '${texts.join('\n')}$terminator';
  }

  @override
  void dispose() => controller.dispose();

  factory RichTextBody.fromSource(String source) {
    final projection = MarkdownProjection.of(source);
    final delta = Delta();
    final blocks = <String>[];
    for (final block in projection.blocks) {
      switch (block.kind) {
        case 'blank':
          blocks.add('');
        case 'heading':
          _insertInline(delta, block.text, <String, dynamic>{
            'header': block.headingLevel ?? 1,
          });
          blocks.add(block.text);
        case 'bullet':
          _insertInline(delta, block.text, quill.Attribute.ul.toJson());
          blocks.add(block.text);
        case 'checklist':
          _insertInline(delta, block.text, _listAttributes(block.checked));
          blocks.add(block.text);
        case 'ordered':
          _insertInline(delta, block.text, quill.Attribute.ol.toJson());
          blocks.add(block.text);
        case 'paragraph':
          if (block.text.isEmpty) {
            delta.insert('\n');
          } else {
            final lines = block.text.split('\n');
            for (final line in lines) {
              _insertInline(delta, line, const <String, dynamic>{});
            }
          }
          blocks.add(block.text);
        case 'image':
          delta.insert(quill.BlockEmbed.image(_imageId(block)).toJson());
          delta.insert('\n');
          blocks.add(_imageKey(block));
        default:
          throw StateError('no line shape for a ${block.kind} block');
      }
    }
    if (delta.isEmpty) delta.insert('\n');
    return RichTextBody._(
      projection,
      blocks,
      quill.QuillController(
        document: quill.Document.fromDelta(delta),
        selection: const TextSelection.collapsed(offset: 0),
      ),
    );
  }

  String markdown() {
    final blocks = _projection.blocks;

    if (blocks.isEmpty) return documentAsMarkdown();
    final decoded = decode(controller.document, blocks);
    final current = decoded.tokens;

    final lines = documentLines(controller.document);
    if (current.length != _blocks.length ||
        decoded.linesUsed + decoded.linesContinued !=
            _contentLineCount(lines)) {
      return documentAsMarkdown();
    }
    final out = StringBuffer();
    for (var index = 0; index < blocks.length; index++) {
      final block = blocks[index];

      final token = current[index];

      final ownMarker = block.kind == 'image' ? _imageKey(block) : null;
      if (ownMarker != null &&
          !token.lines.any((line) => line.marker == ownMarker)) {
        final above = [
          for (final line in token.lines)
            if (line.isMarker) line.marker,
        ];
        if (above.isNotEmpty) out.write('${above.join('\n')}\n');
        continue;
      }
      if (token.sameAs(
        _blocks[index],
        block.headingLevel,
        checked: block.checked,
        listKind: _carriedListKind(block),
      )) {
        out.write(block.source);
        continue;
      }
      out.write(_emit(block, token));
    }
    return out.toString();
  }

  bool removeImageMarker(String attachmentId) {
    final document = controller.document;
    final stored = _projection.blocks.any(
      (block) => block.kind == 'image' && _imageId(block) == attachmentId,
    );
    for (final line in documentLines(document)) {
      var offset = line.documentOffset;
      for (final child in line.children) {
        if (child is quill.Embed && '${child.value.data}' == attachmentId) {
          document.delete(offset, 1);
          if (!stored) _rejoinLineEmptiedByMarker(document, offset);
          final last = document.length - 1;
          controller.updateSelection(
            TextSelection.collapsed(offset: offset.clamp(0, last)),
            quill.ChangeSource.local,
          );
          return true;
        }
        offset += child.length;
      }
    }
    return false;
  }
}

void _rejoinLineEmptiedByMarker(quill.Document document, int at) {
  final lines = documentLines(document);
  if (lines.length <= 1) return;
  for (var index = 0; index < lines.length; index++) {
    final line = lines[index];
    if (at < line.documentOffset || at >= line.documentOffset + line.length) {
      continue;
    }

    if (line.documentOffset + line.length >= document.length) return;
    if (line.toPlainText().trim().isNotEmpty) return;

    document.delete(line.documentOffset, 1);
    if (index == 0) return;
    final above = lines[index - 1];
    document.delete(above.documentOffset + above.length - 1, 1);
    return;
  }
}

String _layoutOf(ProjectedBlock block) {
  final content = _content(block);
  return content.length >= block.source.length
      ? ''
      : block.source.substring(content.length);
}

final class BlockLine {
  const BlockLine.text(this.text, {this.listKind})
    : marker = null,
      shared = false;

  const BlockLine.marker(this.marker, {this.shared = false})
    : text = '',
      listKind = null;

  final bool shared;

  final String text;

  final String? marker;

  final String? listKind;

  bool get isMarker => marker != null;

  @override
  String toString() => marker ?? text;
}

final class BlockToken {
  const BlockToken(
    this.lines, {
    this.headingLevel,
    this.checked,
    this.listKind,
  });

  String get content => [
    for (final line in lines)
      if (!line.isMarker) line.text,
  ].join('\n');

  final List<BlockLine> lines;

  final int? headingLevel;

  final bool? checked;

  final String? listKind;

  bool sameAs(String content, int? level, {bool? checked, String? listKind}) =>
      this.content == content &&
      headingLevel == level &&
      this.checked == checked &&
      this.listKind == listKind &&
      !lines.any((line) => line.isMarker);

  @override
  String toString() =>
      headingLevel == null ? content : 'h$headingLevel $content';
}

String _emit(ProjectedBlock block, BlockToken token) {
  if (token.lines.any((line) => line.isMarker)) {
    return _emitLines(block, token);
  }

  if (block.kind == 'paragraph' &&
      token.lines.any((line) => _isTextList(line.listKind))) {
    return _emitListLines(block, token);
  }
  final text = token.content;
  final terminator = _content(block).endsWith('\n') ? '\n' : '';
  final layout = _layoutOf(block);

  final listMarker = _listMarkerOf(block, token);
  if (listMarker != null) {
    return '$listMarker$text$terminator$layout';
  }
  switch (block.kind) {
    case 'heading':
      return '${'#' * (block.headingLevel ?? 1)} $text$terminator$layout';
    case 'image':
      return text + layout;
    default:
      final level = token.headingLevel;
      if (level != null) {
        return '${'#' * level} $text$terminator$layout';
      }
      return '$text$terminator$layout';
  }
}

String? _carriedListKind(ProjectedBlock block) => switch (block.kind) {
  'bullet' => quill.Attribute.ul.value,
  'ordered' => quill.Attribute.ol.value,
  'checklist' =>
    block.checked == true
        ? quill.Attribute.checked.value
        : quill.Attribute.unchecked.value,
  _ => null,
};

bool _isTextList(String? kind) => kind == 'bullet' || kind == 'ordered';

String _emitListLines(ProjectedBlock block, BlockToken token) {
  final terminator = _content(block).endsWith('\n') ? '\n' : '';
  final buffer = StringBuffer();
  var ordered = 0;
  for (var index = 0; index < token.lines.length; index++) {
    if (index > 0) buffer.write('\n');
    final line = token.lines[index];
    final kind = line.listKind;
    String? marker;
    if (kind == 'bullet') {
      marker = '- ';
    } else if (kind == 'ordered') {
      marker = '${++ordered}. ';
    }
    if (kind != 'ordered') ordered = 0;
    buffer.write(marker == null ? line.text : '$marker${line.text}');
  }
  buffer.write(terminator);
  buffer.write(_layoutOf(block));
  return buffer.toString();
}

String? _listMarkerOf(ProjectedBlock block, BlockToken token) {
  if (token.checked != null) return _checklistPrefix(token.checked);
  switch (token.listKind) {
    case 'bullet':
      return '- ';
    case 'ordered':
      return '${block.orderedNumber ?? 1}. ';
  }

  return null;
}

String _checklistPrefix(bool? checked) =>
    '- ${checked == true ? checklistCheckedMarker : checklistUncheckedMarker} ';

String _withoutExtraBlanks(String markdown) =>
    markdown.replaceAll(RegExp(r'\n{3,}'), '\n\n');

String _emitLines(ProjectedBlock block, BlockToken token) {
  final terminator = _content(block).endsWith('\n') ? '\n' : '';
  final buffer = StringBuffer();
  for (var index = 0; index < token.lines.length; index++) {
    final line = token.lines[index];
    if (!line.isMarker) {
      buffer.write(_linePrefix(block, line.text));

      final precededByMarker = index > 0 && token.lines[index - 1].isMarker;
      if (!(line.text.isEmpty && precededByMarker)) buffer.write(terminator);
      continue;
    }

    final next = index + 1 < token.lines.length ? token.lines[index + 1] : null;
    if (line.shared) {
      buffer.write('${line.marker!}\n');

      if (index == 0 && next != null) buffer.write('\n');
      continue;
    }
    if (index > 0) buffer.write('\n');
    buffer.write('${line.marker!}\n');

    if (next != null) buffer.write('\n');
  }

  buffer.write(_layoutOf(block));
  return _withoutExtraBlanks(buffer.toString());
}

String _linePrefix(ProjectedBlock block, String text) {
  switch (block.kind) {
    case 'heading':
      return '${'#' * (block.headingLevel ?? 1)} $text';
    case 'bullet':
      return '- $text';
    case 'checklist':
      return '${_checklistPrefix(block.checked)}$text';
    case 'ordered':
      return '${block.orderedNumber ?? 1}. $text';
    default:
      return text;
  }
}

String _content(ProjectedBlock block) {
  final layout = block.layout > 0 && block.layout <= block.source.length
      ? block.layout
      : block.source.length;
  return block.source.substring(0, layout);
}

String _imageId(ProjectedBlock block) {
  final marker = attachmentMarkerIn(block.source);
  if (marker == null) throw StateError('image block without a marker');
  return marker.attachmentId;
}

String _imageKey(ProjectedBlock block) =>
    '![image](synapse-attachment:${_imageId(block)})';

({List<BlockToken> tokens, int linesUsed, int linesContinued}) decode(
  quill.Document document,
  List<ProjectedBlock> blocks,
) {
  final lines = documentLines(document);
  final out = <BlockToken>[];
  final pending = <String>[];
  var cursor = 0;
  var used = 0;
  var continued = 0;
  for (var index = 0; index < blocks.length; index++) {
    final block = blocks[index];

    final nextKind = index + 1 < blocks.length ? blocks[index + 1].kind : null;
    final decoded = _decodeBlock(block, lines, cursor, pending, nextKind);
    pending
      ..clear()
      ..addAll(decoded.pending);
    cursor = decoded.cursor;
    used += decoded.used;
    continued += decoded.continued;
    out.add(decoded.token);
  }

  if (pending.isNotEmpty) {
    final last = out.removeLast();
    out.add(
      BlockToken([
        ...last.lines,
        for (final marker in pending) BlockLine.marker(marker),
      ], headingLevel: last.headingLevel),
    );
  }
  return (tokens: out, linesUsed: used, linesContinued: continued);
}

final class _DecodedBlock {
  const _DecodedBlock(
    this.token,
    this.cursor,
    this.used,
    this.pending, {
    this.continued = 0,
  });

  final BlockToken token;

  final int cursor;

  final int used;

  final int continued;

  final List<String> pending;
}

_DecodedBlock _decodeBlock(
  ProjectedBlock block,
  List<quill.Line> lines,
  int cursor,
  List<String> pending,
  String? nextKind,
) {
  switch (block.kind) {
    case 'blank':
      return _DecodedBlock(BlockToken(const []), cursor, 0, pending);
    case 'paragraph':
      final expected = block.text.isEmpty
          ? const <String>['']
          : block.text.split('\n');
      final tokens = <BlockLine>[];
      final leftovers = <String>[];
      var used = 0;
      var continued = 0;
      int? level;
      bool? checked;
      String? listKind;
      var index = 0;
      while (index < expected.length) {
        if (cursor >= lines.length) {
          tokens.add(const BlockLine.text(''));
          index++;
          continue;
        }
        final line = lines[cursor];
        if (_isMarkerLine(line)) {
          break;
        }
        level ??= _headerOf(line);

        checked ??= listCheckedOf(line);
        listKind ??= listKindOf(line);

        final head = pending.isEmpty ? _headMarkersOf(line) : const <String>[];

        for (final marker in head) {
          tokens.add(BlockLine.marker(marker, shared: true));
        }
        var words = _strip(markdownInline(line));
        tokens.add(BlockLine.text(words, listKind: listKindOf(line)));
        for (final marker in _tailMarkersOf(line)) {
          tokens.add(BlockLine.marker(marker, shared: true));
        }
        cursor++;
        used += _claimed(lines, cursor - 1);

        while (cursor < lines.length &&
            _isMarkerLine(lines[cursor]) &&
            _continuesExpectedLine(lines, cursor, expected[index], words)) {
          while (cursor < lines.length && _isMarkerLine(lines[cursor])) {
            final markerLine = lines[cursor];
            for (final marker in _headMarkersOf(markerLine)) {
              tokens.add(BlockLine.marker(marker, shared: true));
            }
            for (final marker in _tailMarkersOf(markerLine)) {
              tokens.add(BlockLine.marker(marker, shared: true));
            }
            cursor++;
            used += _claimed(lines, cursor - 1);
          }
          if (cursor >= lines.length) break;
          final rest = lines[cursor];
          for (final marker in _headMarkersOf(rest)) {
            tokens.add(BlockLine.marker(marker, shared: true));
          }
          words = _strip(markdownInline(rest));
          tokens.add(BlockLine.text(words, listKind: listKindOf(rest)));
          for (final marker in _tailMarkersOf(rest)) {
            tokens.add(BlockLine.marker(marker, shared: true));
          }
          cursor++;

          continued += _claimed(lines, cursor - 1);
        }
        index++;
      }

      final nextIsImage = nextKind == 'image';
      while (!nextIsImage &&
          cursor < lines.length &&
          _isMarkerLine(lines[cursor])) {
        final line = lines[cursor];
        for (final marker in _headMarkersOf(line)) {
          tokens.add(BlockLine.marker(marker));
        }
        for (final marker in _tailMarkersOf(line)) {
          tokens.add(BlockLine.marker(marker));
        }
        cursor++;
        used += _claimed(lines, cursor - 1);
      }
      return _DecodedBlock(
        BlockToken(
          tokens,
          headingLevel: level,
          checked: checked,
          listKind: listKind,
        ),
        cursor,
        used,
        leftovers,
        continued: continued,
      );
    case 'heading':
    case 'bullet':
    case 'checklist':
    case 'ordered':
      if (cursor >= lines.length) {
        return _DecodedBlock(BlockToken(const []), cursor, 0, pending);
      }
      final line = lines[cursor];
      final tokens = <BlockLine>[
        for (final marker in pending) BlockLine.marker(marker),
        for (final marker in _headMarkersOf(line)) BlockLine.marker(marker),
        BlockLine.text(_strip(markdownInline(line))),
        for (final marker in _tailMarkersOf(line)) BlockLine.marker(marker),
      ];
      cursor++;
      return _DecodedBlock(
        BlockToken(
          tokens,
          headingLevel: _headerOf(line),
          checked: listCheckedOf(line),
          listKind: listKindOf(line),
        ),
        cursor,
        _claimed(lines, cursor - 1),
        const [],
      );
    case 'image':
      if (cursor >= lines.length) {
        return _DecodedBlock(BlockToken(const []), cursor, 0, pending);
      }
      final line = lines[cursor];
      final id = _embedIdOf(line);
      cursor++;
      return _DecodedBlock(
        BlockToken([
          for (final marker in pending) BlockLine.marker(marker),

          if (id != null) BlockLine.marker('![image](synapse-attachment:$id)'),
        ]),
        cursor,
        _claimed(lines, cursor - 1),
        const [],
      );
    default:
      return _DecodedBlock(
        BlockToken([BlockLine.text(block.source.trim())]),
        cursor,
        0,
        pending,
      );
  }
}

bool _isMarkerLine(quill.Line line) =>
    line.children.isNotEmpty &&
    line.children.every((c) => c is quill.Embed) &&
    _strip(markdownInline(line)).isEmpty;

bool _continuesExpectedLine(
  List<quill.Line> lines,
  int markerCursor,
  String expectedLine,
  String words,
) {
  if (words.isEmpty || words.length >= expectedLine.length) return false;
  if (!expectedLine.startsWith(words)) return false;
  var cursor = markerCursor;
  while (cursor < lines.length && _isMarkerLine(lines[cursor])) {
    cursor++;
  }
  if (cursor >= lines.length) return false;
  final rest = _strip(markdownInline(lines[cursor]));
  if (rest.isEmpty) return false;
  return expectedLine.startsWith('$words$rest');
}

List<String> _headMarkersOf(quill.Line line) {
  final found = <String>[];
  for (final child in line.children) {
    if (child is! quill.Embed) break;
    found.add('![image](synapse-attachment:${child.value.data})');
  }
  return found;
}

List<String> _tailMarkersOf(quill.Line line) {
  final found = <String>[];
  final head = _headMarkersOf(line);
  for (final child in line.children.toList().reversed) {
    if (child is! quill.Embed) break;
    found.insert(0, '![image](synapse-attachment:${child.value.data})');
  }

  return found.length == head.length ? const <String>[] : found;
}

String _documentLineAsMarkdown(quill.Line line) {
  final head = _headMarkersOf(line);
  final tail = _tailMarkersOf(line);
  final words = _strip(markdownInline(line));
  if (head.isNotEmpty && words.isEmpty && tail.isEmpty) {
    return head.first;
  }
  final buffer = StringBuffer();
  for (final marker in head) {
    buffer.write('$marker\n');
  }
  buffer.write(words);
  for (final marker in tail) {
    buffer.write('\n$marker');
  }
  return buffer.toString();
}

int _contentLineCount(List<quill.Line> lines) => lines.isEmpty
    ? 0
    : (_isTerminator(lines, lines.length - 1)
          ? lines.length - 1
          : lines.length);

int _claimed(List<quill.Line> lines, int cursor) =>
    _isTerminator(lines, cursor) ? 0 : 1;

bool _isTerminator(List<quill.Line> lines, int cursor) =>
    cursor == lines.length - 1 && _isBlankLine(lines[cursor]);

bool _isBlankLine(quill.Line line) =>
    line.children.isEmpty ||
    line.children.every(
      (child) => child is! quill.Embed && child.toPlainText().trim().isEmpty,
    );

int? _headerOf(quill.Line line) {
  final value = line.style.toJson()?['header'];
  return value is int ? value : null;
}

bool? listCheckedOf(quill.Line line) {
  final value = listKindOf(line);
  if (value == quill.Attribute.checked.value) return true;
  if (value == quill.Attribute.unchecked.value) return false;
  return null;
}

String? listKindOf(quill.Line line) =>
    line.style.toJson()?[quill.Attribute.list.key]?.toString();

String markdownInline(quill.Line line) {
  final buffer = StringBuffer();
  for (final child in line.children) {
    if (child is! quill.QuillText) continue;
    final text = child.value;
    if (text.isEmpty) continue;
    final attributes = child.style.toJson();
    buffer.write(
      _inlineSpelling(
        text,
        strong: _isOn(attributes, quill.Attribute.bold.key),
        emphasis: _isOn(attributes, quill.Attribute.italic.key),
        code: _isOn(attributes, quill.Attribute.inlineCode.key),
      ),
    );
  }
  return buffer.toString();
}

String _inlineSpelling(
  String text, {
  required bool strong,
  required bool emphasis,
  required bool code,
}) {
  final body = code ? '`$text`' : _escaped(text);
  if (strong && emphasis) return '***$body***';
  if (strong) return '**$body**';
  if (emphasis) return '*$body*';
  return body;
}

String _escaped(String text) {
  final buffer = StringBuffer();
  for (final character in text.split('')) {
    if (character == r'\' || character == '*' || character == '`') {
      buffer.write(r'\');
    }
    buffer.write(character);
  }
  return buffer.toString();
}

bool _isOn(Map<String, dynamic>? attributes, String key) {
  final value = attributes?[key];
  return value == true || (value is String && value.isNotEmpty);
}

Map<String, dynamic> _listAttributes(bool? checked) => checked == true
    ? quill.Attribute.checked.toJson()
    : quill.Attribute.unchecked.toJson();

TextSelection insertImageMarker(
  quill.QuillController controller,
  int offset,
  String attachmentId,
) {
  final document = controller.document;
  final plain = document.toPlainText();

  final wasEmpty = plain.replaceAll('\n', '').isEmpty;

  var at = offset.clamp(0, plain.length);
  if (plain.isEmpty) at = 0;

  if (at > 0 && at == plain.length && plain[at - 1] == '\n') at--;

  final insideLine =
      at > 0 && at < plain.length && plain[at - 1] != '\n' && plain[at] != '\n';
  if (insideLine) {
    document.insert(at, '\n');
    at++;
  }
  document.insert(at, quill.BlockEmbed.image(attachmentId));
  if (insideLine) document.insert(at + 1, '\n');

  final markerLine = documentLines(document).firstWhere(
    (line) =>
        line.documentOffset <= at && at < line.documentOffset + line.length,
  );
  final children = markerLine.children.toList();
  final markerIndex = children.indexWhere(
    (child) => child is quill.Embed && '${child.value.data}' == attachmentId,
  );
  final marker = children[markerIndex] as quill.Embed;
  var markerStart = markerLine.documentOffset;
  for (var index = 0; index < markerIndex; index++) {
    markerStart += children[index].length;
  }
  final textBelowSharesTheLine = markerIndex < children.length - 1;
  int caret;
  if (textBelowSharesTheLine || wasEmpty) {
    caret = markerStart + marker.length;
  } else {
    if (markerLine.documentOffset + markerLine.length >= document.length) {
      document.insert(document.length - 1, '\n');
    }
    caret = markerLine.documentOffset + markerLine.length;
  }
  final selection = TextSelection.collapsed(
    offset: caret.clamp(0, document.length - 1),
  );
  controller.updateSelection(selection, quill.ChangeSource.local);
  return selection;
}

Map<String, dynamic>? _attributesOrNull(Map<String, dynamic> attributes) =>
    attributes.isEmpty ? null : attributes;

void _insertInline(
  Delta delta,
  String text,
  Map<String, dynamic> blockAttributes,
) {
  final spans = _inlineParser.parseInline(text);
  if (spans.isEmpty) {
    delta.insert('\n', _attributesOrNull(blockAttributes));
    return;
  }
  for (final span in spans) {
    final attributes = <String, dynamic>{...blockAttributes};
    if (span.strong) attributes[quill.Attribute.bold.key] = true;
    if (span.emphasis) attributes[quill.Attribute.italic.key] = true;
    if (span.code) attributes[quill.Attribute.inlineCode.key] = true;
    delta.insert(span.text, _attributesOrNull(attributes));
  }
  delta.insert('\n', _attributesOrNull(blockAttributes));
}

List<quill.Line> documentLines(quill.Document document) {
  final lines = <quill.Line>[];
  void collect(Iterable<quill.Node> children) {
    for (final child in children) {
      if (child is quill.Line) {
        lines.add(child);
      } else if (child is quill.Block) {
        collect(child.children);
      }
    }
  }

  collect(document.root.children);
  return lines;
}

String? _embedIdOf(quill.Line line) {
  for (final child in line.children) {
    if (child is quill.Embed) return '${child.value.data}';
  }
  return null;
}

String _strip(String text) =>
    text.endsWith('\n') ? text.substring(0, text.length - 1) : text;
