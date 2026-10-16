library;

import 'package:flutter/widgets.dart' show TextSelection;
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_quill/quill_delta.dart' show Delta;
import 'package:synapse_core/synapse_core.dart';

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
        _strip(line.toPlainText()),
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
          delta.insert('${block.text}\n', <String, dynamic>{
            'header': block.headingLevel ?? 1,
          });
          blocks.add(block.text);
        case 'bullet':
          delta.insert('${block.text}\n', quill.Attribute.ul.toJson());
          blocks.add(block.text);
        case 'ordered':
          delta.insert('${block.text}\n', quill.Attribute.ol.toJson());
          blocks.add(block.text);
        case 'paragraph':
          final lines = block.text.isEmpty
              ? <String>['']
              : block.text.split('\n');
          for (final line in lines) {
            delta.insert('$line\n', const <String, dynamic>{});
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

      if (current[index] == _blocks[index]) {
        out.write(block.source);
        continue;
      }
      out.write(_emit(block, current[index]));
    }
    return out.toString();
  }
}

String _emit(ProjectedBlock block, String text) {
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
      final number = RegExp(r'^[ \t]*(\d{1,9})\.[ \t]+')
          .firstMatch(block.source);
      return '${number?.group(1) ?? '1'}. $text$terminator$layout';
    case 'image':
      return text + layout;
    default:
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

List<String> decode(quill.Document document, List<ProjectedBlock> blocks) {
  final lines = documentLines(document);
  final out = <String>[];
  var cursor = 0;
  for (final block in blocks) {
    switch (block.kind) {
      case 'blank':
        out.add('');
      case 'paragraph':
        final count = block.text.isEmpty ? 1 : block.text.split('\n').length;
        final parts = <String>[];
        for (var index = 0; index < count && cursor < lines.length; index++) {
          parts.add(_strip(lines[cursor++].toPlainText()));
        }
        out.add(parts.join('\n'));
      case 'heading':
      case 'bullet':
      case 'ordered':
        out.add(
          cursor < lines.length ? _strip(lines[cursor++].toPlainText()) : '',
        );
      case 'image':
        out.add(
          cursor < lines.length
              ? '![image](synapse-attachment:${_embedId(lines[cursor++])})'
              : '',
        );
      default:
        out.add(block.source.trim());
    }
  }
  return out;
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
