library;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../tokens/color_tokens.dart';
import '../tokens/paper.dart';
import '../tokens/scales.dart';
import 'citation_chip.dart';
import 'marked_text.dart';
import 'markdown_text.dart';

const Key noteCardGestureKey = Key('note-card-gesture');

class NoteCard extends StatefulWidget {
  const NoteCard({
    required this.title,
    this.subtitle,
    this.titleMarks = const <TextRange>[],
    this.citation,
    this.onTap,
    this.onLongPress,
    this.foldEnabled = true,
    super.key,
  });

  final String title;

  final List<TextRange> titleMarks;

  final String? subtitle;

  final CitationChip? citation;

  final VoidCallback? onTap;

  final VoidCallback? onLongPress;

  final bool foldEnabled;

  @override
  State<NoteCard> createState() => _NoteCardState();
}

class _NoteCardState extends State<NoteCard> {
  double? _fold;

  Offset? _dragStart;

  double? _foldAtStart;

  final GlobalKey _paperKey = GlobalKey(debugLabel: 'note card paper');

  Size _size = Size.zero;

  PaperFold get _geometry => PaperFold(
    size: _size.isEmpty ? const Size(1, 1) : _size,
    fold: _fold ?? SynapsePaper.restingFold(_size.height),
  );

  void _measure() {
    final box = _paperKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize || box.size.isEmpty) return;
    if (box.size == _size || !mounted) return;
    setState(() => _size = box.size);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;
    final subtitle = widget.subtitle;

    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());

    final geometry = _geometry;

    final content = ListTile(
      leading: widget.citation,
      title: widget.titleMarks.isEmpty
          ? Text(
              widget.title,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            )
          : MarkedText(
              widget.title,
              marks: widget.titleMarks,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
      subtitle: subtitle == null
          ? null
          : MarkdownText(
              subtitle,

              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
    );

    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: SynapseSpacing.sm),
        child: GestureDetector(
          key: noteCardGestureKey,
          behavior: HitTestBehavior.deferToChild,
          excludeFromSemantics: true,

          dragStartBehavior: DragStartBehavior.down,
          onHorizontalDragStart: widget.foldEnabled
              ? (details) => _dragTo(details.localPosition, start: true)
              : null,
          onHorizontalDragUpdate: widget.foldEnabled
              ? (details) => _dragTo(details.localPosition)
              : null,
          onHorizontalDragCancel: widget.foldEnabled ? _release : null,
          onHorizontalDragEnd: widget.foldEnabled ? (_) => _release() : null,
          child: CustomPaint(
            key: _paperKey,
            painter: NoteCardPaperPainter(
              geometry: geometry,
              paper: colors.surface,
              back: SynapsePaper.back(colors.surface, colors),
              crease: SynapsePaper.crease(colors.surface, colors),
              creaseShadow: SynapsePaper.creaseShadow(colors.surface, colors),
              radius: const Radius.circular(SynapseRadius.lg),
            ),
            child: ClipPath(
              clipper: NoteCardPaperClipper(geometry.fold),

              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: SynapsePaper.cardHeight,
                ),
                child: Align(heightFactor: 1, child: content),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _dragTo(Offset pointer, {bool start = false}) {
    if (!mounted || _size.isEmpty) return;
    if (start) {
      _dragStart = pointer;

      _foldAtStart = _fold ?? SynapsePaper.restingFold(_size.height);
    }
    final origin = _dragStart ?? pointer;
    final next = PaperFold.forTravel(
      size: _size,
      travel: pointer - origin,
      folded: _foldAtStart,
    ).fold;
    if (next == _fold) return;
    setState(() => _fold = next);
  }

  void _release() {
    if (!mounted) return;
    _dragStart = null;
    _foldAtStart = null;
    if (_fold == null) return;
    setState(() => _fold = null);
  }
}

class NoteCardPaperClipper extends CustomClipper<Path> {
  const NoteCardPaperClipper(this.fold);

  final double? fold;

  @override
  Path getClip(Size size) => PaperFold(
    size: size,
    fold: fold ?? SynapsePaper.restingFold(size.height),
  ).bodyPath(const Radius.circular(SynapseRadius.lg));

  @override
  bool shouldReclip(NoteCardPaperClipper oldClipper) => oldClipper.fold != fold;
}

class NoteCardPaperPainter extends CustomPainter {
  const NoteCardPaperPainter({
    required this.geometry,
    required this.paper,
    required this.back,
    required this.crease,
    required this.creaseShadow,
    required this.radius,
  });

  final PaperFold geometry;

  final Color paper;

  final Color back;

  final Color crease;

  final Color creaseShadow;

  final Radius radius;

  @override
  void paint(Canvas canvas, Size size) {
    final body = geometry.bodyPath(radius);
    final flap = geometry.flapPath(radius);

    canvas.save();
    canvas.clipPath(body);
    canvas.drawPath(body, Paint()..color = paper);
    canvas.restore();

    canvas.save();
    canvas.clipPath(flap);
    canvas.drawPath(flap, Paint()..color = back);
    canvas.restore();

    _paintCreaseShadow(canvas, body, flap);

    _paintCreaseLine(canvas);
  }

  void _paintCreaseLine(Canvas canvas) {
    canvas.drawLine(
      geometry.crease.from,
      geometry.crease.to,
      Paint()
        ..color = crease
        ..strokeWidth = SynapsePaper.creaseWidth
        ..style = PaintingStyle.stroke,
    );
  }

  void _paintCreaseShadow(Canvas canvas, Path body, Path flap) {
    final from = geometry.crease.from;
    final to = geometry.crease.to;
    final along = to - from;
    final length = along.distance;
    if (length == 0) return;

    final intoSheet = Offset(-along.dy, along.dx) / length;
    final reach = intoSheet * SynapsePaper.creaseShadowWidth;
    final band = Path()..addPolygon([from, to, to + reach, from + reach], true);

    canvas.save();
    canvas.clipPath(body);
    canvas.clipPath(flap);
    canvas.drawPath(band, Paint()..color = creaseShadow);
    canvas.restore();
  }

  @override
  bool shouldRepaint(NoteCardPaperPainter oldDelegate) =>
      oldDelegate.geometry.fold != geometry.fold ||
      oldDelegate.geometry.size != geometry.size ||
      oldDelegate.paper != paper ||
      oldDelegate.back != back ||
      oldDelegate.crease != crease ||
      oldDelegate.creaseShadow != creaseShadow ||
      oldDelegate.radius != radius;
}
