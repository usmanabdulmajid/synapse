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

  String _documentAsParagraphs() {
    final texts = [
      for (final line in documentLines(controller.document))
        _strip(markdownInline(line)),
    ];

    final terminator = _projection.rebuild().endsWith('\n') ? '\n' : '';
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
        case 'ordered':
          _insertInline(delta, block.text, quill.Attribute.ol.toJson());
          blocks.add(block.text);
        case 'paragraph':
          if (block.text.isEmpty) {
            delta.insert('\n', const <String, dynamic>{});
          } else {
            final lines = block.text.split('\n');
            for (final line in lines) {
              _insertInline(delta, line, const <String, dynamic>{});
            }
          }
          blocks.add(block.text);
        case 'image':
          delta.insert(quill.BlockEmbed.image(_imageId(block)));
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

    if (blocks.isEmpty) return _documentAsParagraphs();
    final current = decode(controller.document, blocks);
    if (current.length != _blocks.length) {
      return _documentAsParagraphs();
    }
    final out = StringBuffer();
    for (var index = 0; index < blocks.length; index++) {
      final block = blocks[index];

      if (current[index].sameAs(_blocks[index], block.headingLevel)) {
        out.write(block.source);
        continue;
      }
      out.write(_emit(block, current[index]));
    }
    return out.toString();
  }
}

final class BlockToken {
  const BlockToken(this.content, {this.headingLevel});

  final String content;

  final int? headingLevel;

  bool sameAs(String content, int? level) =>
      this.content == content && headingLevel == level;

  @override
  String toString() =>
      headingLevel == null ? content : 'h$headingLevel $content';
}

String _emit(ProjectedBlock block, BlockToken token) {
  final text = token.content;
  final terminator = _content(block).endsWith('\n') ? '\n' : '';

  final layout = block.layout > 0 && block.layout <= block.source.length
      ? block.source.substring(block.layout)
      : '';
  switch (block.kind) {
    case 'heading':
      return '${'#' * (block.headingLevel ?? 1)} $text$terminator$layout';
    case 'bullet':
      return '- $text$terminator$layout';
    case 'ordered':
      return '${block.orderedNumber ?? 1}. $text$terminator$layout';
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

List<BlockToken> decode(quill.Document document, List<ProjectedBlock> blocks) {
  final lines = documentLines(document);
  final out = <BlockToken>[];
  var cursor = 0;
  for (final block in blocks) {
    switch (block.kind) {
      case 'blank':
        out.add(const BlockToken(''));
      case 'paragraph':
        final count = block.text.isEmpty ? 1 : block.text.split('\n').length;
        final parts = <String>[];
        int? level;
        for (var index = 0; index < count && cursor < lines.length; index++) {
          final line = lines[cursor++];

          level ??= _headerOf(line);
          parts.add(_strip(markdownInline(line)));
        }
        out.add(BlockToken(parts.join('\n'), headingLevel: level));
      case 'heading':
      case 'bullet':
      case 'ordered':
        if (cursor >= lines.length) {
          out.add(const BlockToken(''));
          break;
        }
        final line = lines[cursor++];
        out.add(
          BlockToken(
            _strip(markdownInline(line)),
            headingLevel: _headerOf(line),
          ),
        );
      case 'image':
        out.add(
          BlockToken(
            cursor < lines.length
                ? '![image](synapse-attachment:${_embedId(lines[cursor++])})'
                : '',
          ),
        );
      default:
        out.add(BlockToken(block.source.trim()));
    }
  }
  return out;
}

int? _headerOf(quill.Line line) {
  final value = line.style.toJson()?['header'];
  return value is int ? value : null;
}

String markdownInline(quill.Line line) {
  final buffer = StringBuffer();
  for (final child in line.children) {
    if (child is! quill.QuillText) continue;
    final text = child.value;
    if (text.isEmpty) continue;

    final attributes = child.style.toJson();
    if (_isOn(attributes, quill.Attribute.bold.key)) {
      buffer.write('**${_escaped(text)}**');
    } else if (_isOn(attributes, quill.Attribute.italic.key)) {
      buffer.write('*${_escaped(text)}*');
    } else if (_isOn(attributes, quill.Attribute.inlineCode.key)) {
      buffer.write('`$text`');
    } else {
      buffer.write(_escaped(text));
    }
  }
  return buffer.toString();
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

void _insertInline(
  Delta delta,
  String text,
  Map<String, dynamic> blockAttributes,
) {
  final spans = _inlineParser.parseInline(text);
  if (spans.isEmpty) {
    delta.insert('\n', blockAttributes);
    return;
  }
  for (final span in spans) {
    final attributes = <String, dynamic>{...blockAttributes};
    if (span.strong) attributes[quill.Attribute.bold.key] = true;
    if (span.emphasis) attributes[quill.Attribute.italic.key] = true;
    if (span.code) attributes[quill.Attribute.inlineCode.key] = true;
    delta.insert(span.text, attributes);
  }
  delta.insert('\n', blockAttributes);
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

String _embedId(quill.Line line) {
  for (final child in line.children) {
    if (child is quill.Embed) return '${child.value.data}';
  }
  return '';
}

String _strip(String text) =>
    text.endsWith('\n') ? text.substring(0, text.length - 1) : text;
