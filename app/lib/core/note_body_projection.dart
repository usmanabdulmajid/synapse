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
          final text = _withoutLayout(block);
          delta.insert('${_content(text)}\n', <String, dynamic>{
            'header': _headingLevel(text),
          });
          blocks.add(_content(text));
        case 'bullet':
          final text = _withoutLayout(block);
          delta.insert('${_content(text)}\n', quill.Attribute.ul.toJson());
          blocks.add(_content(text));
        case 'ordered':
          final text = _withoutLayout(block);
          delta.insert('${_content(text)}\n', quill.Attribute.ol.toJson());
          blocks.add(_content(text));
        case 'paragraph':
          final text = _withoutLayout(block);
          final lines = text.isEmpty ? <String>[''] : text.split('\n');
          for (final line in lines) {
            delta.insert('$line\n', const <String, dynamic>{});
          }
          blocks.add(text);
        case 'image':
          final marker = attachmentMarkerIn(block.source);
          if (marker == null) throw StateError('image block without a marker');
          delta.insert(quill.BlockEmbed.image(marker.attachmentId));
          delta.insert('\n');
          blocks.add(block.source.trim());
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
    final current = decode(controller.document, _projection.blocks);
    if (current.length != _blocks.length) {
      return _projection.rebuildNormalising();
    }
    final dirty = <int>{};
    for (var index = 0; index < _blocks.length; index++) {
      if (current[index] != _blocks[index]) dirty.add(index);
    }
    if (dirty.isEmpty) return _projection.rebuild();
    return _projection.rebuild(dirty: dirty);
  }
}

List<String> decode(quill.Document document, List<ProjectedBlock> blocks) {
  final lines = <quill.Line>[];
  for (final node in document.root.children) {
    if (node is quill.Line) lines.add(node);
  }
  final out = <String>[];
  var cursor = 0;
  for (final block in blocks) {
    switch (block.kind) {
      case 'blank':
        out.add('');
      case 'paragraph':
        final text = _withoutLayout(block);
        final count = text.isEmpty ? 1 : text.split('\n').length;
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

String _embedId(quill.Line line) {
  for (final child in line.children) {
    if (child is quill.Embed) return '${child.value.data}';
  }
  return '';
}

String _strip(String text) =>
    text.endsWith('\n') ? text.substring(0, text.length - 1) : text;

String _withoutLayout(ProjectedBlock block) {
  final layout = block.layout > 0 && block.layout <= block.source.length
      ? block.layout
      : block.source.length;
  final content = block.source.substring(0, layout);
  return content.endsWith('\n')
      ? content.substring(0, content.length - 1)
      : content;
}

String _content(String source) {
  final line = source.split('\n').first;
  final heading = RegExp(r'^ {0,3}#{1,6}[ \t]+').firstMatch(line);
  if (heading != null) return line.substring(heading.end);
  final bullet = RegExp(r'^[ \t]*[-*+][ \t]+').firstMatch(line);
  if (bullet != null) return line.substring(bullet.end);
  final ordered = RegExp(r'^[ \t]*\d{1,9}\.[ \t]+').firstMatch(line);
  if (ordered != null) return line.substring(ordered.end);
  return line;
}

int _headingLevel(String source) {
  final match = RegExp(r'^ {0,3}(#{1,6})[ \t]+').firstMatch(source);
  return match == null ? 1 : match.group(1)!.length;
}
