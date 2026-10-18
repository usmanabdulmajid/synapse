library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:synapse_core/synapse_core.dart';

import '../tokens/note_type.dart';
import '../tokens/paper_palette.dart';
import '../tokens/scales.dart';
import 'markdown_view.dart';

const Key noteCardPreviewKey = Key('note-card-preview');

const int notePreviewTextLines = 6;

const int notePreviewItemLines = 2;

class NoteCardPreview extends StatelessWidget {
  const NoteCardPreview({
    required this.preview,
    required this.style,
    super.key,
  });

  final NotePreview preview;

  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final plan = NotePreviewPlan.fit(
          preview: preview,
          style: style,
          width: constraints.maxWidth,
          height: constraints.maxHeight,
          textScaler: MediaQuery.textScalerOf(context),
        );
        return Column(
          key: noteCardPreviewKey,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [for (final row in plan.rows) _row(context, row)],
        );
      },
    );
  }

  Widget _row(BuildContext context, NotePreviewRow row) {
    return switch (row) {
      NotePreviewTextRow(:final spans, :final maxLines, :final heading) =>
        Padding(
          padding: const EdgeInsets.only(bottom: SynapseSpacing.xs),
          child: Text.rich(
            inlineText(
              spans,
              heading ? style.copyWith(fontWeight: FontWeight.w700) : style,
            ),
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      NotePreviewListRow(:final spans, :final marker, :final maxLines) =>
        Padding(
          padding: const EdgeInsets.only(bottom: SynapseSpacing.xs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: SynapseNoteType.previewMarkerWidth,

                child: Text(marker, style: style),
              ),
              Expanded(
                child: Text.rich(
                  inlineText(spans, style),
                  maxLines: maxLines,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      NotePreviewCheckRow(:final spans, :final checked, :final maxLines) =>
        Padding(
          padding: const EdgeInsets.only(bottom: SynapseSpacing.xs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: SynapseNoteType.previewMarkerWidth,
                child: Padding(
                  padding: EdgeInsets.only(
                    top:
                        (SynapseNoteType.lineHeight(style) -
                            SynapseSizing.glyphSm) /
                        2,
                  ),
                  child: Icon(
                    checked ? LucideIcons.square_check : LucideIcons.square,
                    size: SynapseSizing.glyphSm,

                    color: checked
                        ? style.color
                        : style.color?.withValues(
                            alpha: SynapsePaperTone.quietInk,
                          ),
                  ),
                ),
              ),
              Expanded(
                child: Text.rich(
                  inlineText(spans, style),
                  maxLines: maxLines,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      NotePreviewImageRow() => Padding(
        padding: const EdgeInsets.only(bottom: SynapseSpacing.xs),
        child: Icon(
          LucideIcons.image,
          size: SynapseSizing.glyphSm,
          color: style.color?.withValues(alpha: SynapsePaperTone.faintInk),
        ),
      ),
      NotePreviewEllipsisRow() => Padding(
        padding: const EdgeInsets.only(bottom: SynapseSpacing.xs),
        child: Text('…', style: style),
      ),
    };
  }
}

@immutable
final class NotePreviewPlan {
  const NotePreviewPlan._(this.rows);

  final List<NotePreviewRow> rows;

  static NotePreviewPlan fit({
    required NotePreview preview,
    required TextStyle style,
    required double width,
    required double height,
    TextScaler textScaler = TextScaler.noScaling,
    int maxTextLines = notePreviewTextLines,
    int maxItemLines = notePreviewItemLines,
  }) {
    final line = textScaler.scale(SynapseNoteType.lineHeight(style));

    final gap = SynapseSpacing.xs;
    final width0 = width;

    final rows = <NotePreviewRow>[];
    var remaining = height;

    var dropped = false;
    var rowEllipsised = false;

    bool place(NotePreviewRow row) {
      if (row.height > remaining + precision) return false;
      rows.add(row);
      remaining -= row.height;
      return true;
    }

    void closeWithEllipsis() {
      if (!dropped || rowEllipsised) return;
      if (rows.any((row) => row is NotePreviewEllipsisRow)) return;
      place(NotePreviewEllipsisRow(height: line + gap));
    }

    for (final block in preview.blocks) {
      switch (block) {
        case PreviewImage():
          if (!place(NotePreviewImageRow(height: line + gap))) {
            dropped = true;
            break;
          }
        case PreviewText(:final spans, :final heading):
          final needed = _linesOf(
            inlineText(spans, style),
            style,
            width0,
            textScaler,
            line,
          );
          final allowed = _linesThatFit(remaining, line, gap, maxTextLines);
          if (allowed < 1) {
            dropped = true;
            break;
          }
          final used = needed < allowed ? needed : allowed;
          place(
            NotePreviewTextRow(
              spans: spans,
              heading: heading,
              maxLines: used,
              height: used * line + gap,
            ),
          );
          if (needed > allowed) {
            dropped = true;

            rowEllipsised = true;
          }
        case PreviewList(
          :final spans,
          :final ordered,
          :final ordinal,
          :final omittedAfter,
        ):
          final marker = ordered ? '${ordinal ?? 1}.' : '•';
          final allowed = _linesThatFit(remaining, line, gap, maxItemLines);
          if (allowed < 1) {
            dropped = true;
            break;
          }
          final needed = _linesOf(
            inlineText(spans, style),
            style,
            width0 - SynapseNoteType.previewMarkerWidth,
            textScaler,
            line,
          );
          final used = needed < allowed ? needed : allowed;
          place(
            NotePreviewListRow(
              spans: spans,
              marker: marker,
              maxLines: used,
              height: used * line + gap,
            ),
          );
          if (omittedAfter) dropped = true;
          if (needed > allowed) {
            dropped = true;
            rowEllipsised = true;
          }
        case PreviewChecklist(
          :final spans,
          :final checked,
          :final omittedAfter,
        ):
          final allowed = _linesThatFit(remaining, line, gap, maxItemLines);
          if (allowed < 1) {
            dropped = true;
            break;
          }
          final needed = _linesOf(
            inlineText(spans, style),
            style,
            width0 - SynapseNoteType.previewMarkerWidth,
            textScaler,
            line,
          );
          final used = needed < allowed ? needed : allowed;
          place(
            NotePreviewCheckRow(
              spans: spans,
              checked: checked,
              maxLines: used,
              height: used * line + gap,
            ),
          );
          if (omittedAfter) dropped = true;
          if (needed > allowed) {
            dropped = true;
            rowEllipsised = true;
          }
      }
      if (dropped && rowEllipsised) break;
    }

    closeWithEllipsis();
    return NotePreviewPlan._(List<NotePreviewRow>.unmodifiable(rows));
  }

  static const double precision = 0.5;

  static int _linesThatFit(double remaining, double line, double gap, int cap) {
    final fit = ((remaining - gap) / line).floor();
    return fit < cap ? (fit < 0 ? 0 : fit) : cap;
  }

  static int _linesOf(
    InlineSpan span,
    TextStyle style,
    double width,
    TextScaler textScaler,
    double line,
  ) {
    if (width <= 0) return 1;
    final painter = TextPainter(
      text: span,
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
      maxLines: null,
    )..layout(maxWidth: width);
    final height = painter.height;
    painter.dispose();
    final lines = (height / line).round();
    return lines < 1 ? 1 : lines;
  }
}

sealed class NotePreviewRow {
  const NotePreviewRow({required this.height});

  final double height;
}

final class NotePreviewTextRow extends NotePreviewRow {
  const NotePreviewTextRow({
    required this.spans,
    required this.heading,
    required this.maxLines,
    required super.height,
  });

  final List<InlineMarkdownSpan> spans;

  final bool heading;

  final int maxLines;
}

final class NotePreviewListRow extends NotePreviewRow {
  const NotePreviewListRow({
    required this.spans,
    required this.marker,
    required this.maxLines,
    required super.height,
  });

  final List<InlineMarkdownSpan> spans;

  final String marker;

  final int maxLines;
}

final class NotePreviewCheckRow extends NotePreviewRow {
  const NotePreviewCheckRow({
    required this.spans,
    required this.checked,
    required this.maxLines,
    required super.height,
  });

  final List<InlineMarkdownSpan> spans;

  final bool checked;

  final int maxLines;
}

final class NotePreviewImageRow extends NotePreviewRow {
  const NotePreviewImageRow({required super.height});
}

final class NotePreviewEllipsisRow extends NotePreviewRow {
  const NotePreviewEllipsisRow({required super.height});
}
