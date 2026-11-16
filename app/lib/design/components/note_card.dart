library;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:synapse_core/synapse_core.dart';

import '../../l10n/l10n.dart';
import '../tokens/color_tokens.dart';
import '../tokens/motion.dart';
import '../tokens/note_type.dart';
import '../tokens/paper.dart';
import '../tokens/paper_palette.dart';
import '../tokens/scales.dart';
import 'citation_chip.dart';
import 'marked_text.dart';
import 'markdown_text.dart';
import 'note_card_actions.dart';
import 'note_card_preview.dart';

const int noteCardSnippetLines = 3;

@immutable
final class CardSnippet {
  const CardSnippet(
    this.text, {
    this.marks = const <TextRange>[],
    this.checklists = const <CardSnippetCheck>[],
  });

  factory CardSnippet.fromPassage(
    String passage, {
    String? source,
    List<TextRange> marks = const <TextRange>[],
  }) => CardSnippet(
    passage,
    marks: marks,
    checklists: source == null
        ? const <CardSnippetCheck>[]
        : _checklistsIn(passage, source),
  );

  final String text;

  final List<TextRange> marks;

  final List<CardSnippetCheck> checklists;

  static List<CardSnippetCheck> _checklistsIn(String passage, String source) {
    final passageLines = passage.split('\n');
    final sourceLines = source.split('\n');
    if (passageLines.length != sourceLines.length) {
      return const <CardSnippetCheck>[];
    }

    final checklists = <CardSnippetCheck>[];
    var offset = 0;
    for (var index = 0; index < passageLines.length; index++) {
      final line = passageLines[index];
      final marker = checklistMarkerIn(sourceLines[index]);
      if (marker != null) {
        final words = withoutAttachmentMarkers(
          checklistMarkerText(sourceLines[index]),
        );

        if (words.isNotEmpty && line.endsWith(words)) {
          final prefix = line.length - words.length;
          if (prefix > 0) {
            checklists.add(
              CardSnippetCheck(
                marker: TextRange(start: offset, end: offset + prefix),
                checked: marker == checklistCheckedMarker,
              ),
            );
          }
        }
      }
      offset += line.length + 1;
    }
    return checklists;
  }

  @override
  bool operator ==(Object other) =>
      other is CardSnippet &&
      other.text == text &&
      other.marks.length == marks.length &&
      Iterable<int>.generate(marks.length)
          .every((i) => other.marks[i] == marks[i]) &&
      other.checklists.length == checklists.length &&
      Iterable<int>.generate(checklists.length)
          .every((i) => other.checklists[i] == checklists[i]);

  @override
  int get hashCode =>
      Object.hash(text, Object.hashAll(marks), Object.hashAll(checklists));

  @override
  String toString() =>
      'CardSnippet(${text.length} chars, ${marks.length} marks, '
      '${checklists.length} boxes)';
}

@immutable
final class CardSnippetCheck {
  const CardSnippetCheck({required this.marker, required this.checked});

  final TextRange marker;

  final bool checked;

  @override
  bool operator ==(Object other) =>
      other is CardSnippetCheck &&
      other.marker == marker &&
      other.checked == checked;

  @override
  int get hashCode => Object.hash(marker, checked);

  @override
  String toString() => 'CardSnippetCheck($marker, checked: $checked)';
}

const Key noteCardGestureKey = Key('note-card-gesture');

class NoteCard extends StatefulWidget {
  const NoteCard({
    required this.title,
    this.subtitle,
    this.preview,
    this.paper,
    this.snippet,
    this.caption,
    this.semanticsHint,
    this.titleMarks = const <TextRange>[],
    this.citation,
    this.onTap,
    this.onLongPress,
    this.onLongPressRecognized,
    this.onDelete,
    this.onShare,
    this.foldEnabled = true,
    super.key,
  });

  final String title;

  final List<TextRange> titleMarks;

  final String? subtitle;

  final NotePreview? preview;

  final CardSnippet? snippet;

  final String? caption;

  final String? semanticsHint;

  final SynapsePaperTone? paper;

  final CitationChip? citation;

  final VoidCallback? onTap;

  final VoidCallback? onLongPress;

  final VoidCallback? onLongPressRecognized;

  final VoidCallback? onDelete;

  final VoidCallback? onShare;

  final bool foldEnabled;

  @override
  State<NoteCard> createState() => _NoteCardState();
}

Map<NoteCardAction, CustomSemanticsAction> _actionNames(
  AppLocalizations l10n,
) => {
  for (final action in NoteCardAction.values)
    action: CustomSemanticsAction(label: action.labelIn(l10n)),
};

class _NoteCardState extends State<NoteCard>
    with SingleTickerProviderStateMixin {
  Offset? _foldedCorner;

  bool _armed = false;

  bool _movedBeyondArm = false;

  bool _dragging = false;

  NoteCardAction? _active;

  bool _dispatched = false;

  bool _recognizedLongPress = false;

  bool _selectionPress = false;

  Offset? _dragStart;

  Offset? _foldedCornerAtStart;

  late final AnimationController _foldReset = AnimationController(
    vsync: this,
    duration: SynapseMotion.foldReset,
  )..addListener(_onFoldReset);

  Tween<Offset>? _resetFrom;

  final GlobalKey _paperKey = GlobalKey(debugLabel: 'note card paper');

  Size _size = Size.zero;

  List<NoteCardAction> get _actions => [
    if (widget.onDelete != null) NoteCardAction.delete,
    if (widget.onShare != null) NoteCardAction.share,
  ];

  bool get _revealed => _dragging && _actions.isNotEmpty;

  PaperFold _geometryFor(TextDirection textDirection) {
    final size = _size.isEmpty ? const Size(1, 1) : _size;
    return PaperFold(
      size: size,
      foldedCorner:
          _foldedCorner ??
          SynapsePaper.restingCorner(size, textDirection: textDirection),
      textDirection: textDirection,
    );
  }

  void _measure() {
    final box = _paperKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize || box.size.isEmpty) return;
    if (box.size == _size || !mounted) return;
    setState(() => _size = box.size);
  }

  @override
  void dispose() {
    _foldReset.dispose();
    super.dispose();
  }

  void _onFoldReset() {
    final from = _resetFrom;
    if (from == null || !mounted) return;
    if (_foldReset.status == AnimationStatus.completed) {
      setState(() {
        _foldedCorner = null;
        _resetFrom = null;
      });
      return;
    }
    setState(() => _foldedCorner = from.transform(_foldReset.value));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;
    final subtitle = widget.subtitle;
    final preview = widget.preview;

    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());

    final textDirection = Directionality.of(context);
    final geometry = _geometryFor(textDirection);

    final tone = widget.paper;
    final paperColor = tone?.paper ?? colors.surface;
    final back = tone?.back ?? SynapsePaper.back(colors.surface, colors);
    final crease = tone?.crease ?? SynapsePaper.crease(colors.surface, colors);
    final creaseShadow =
        tone?.creaseShadow ?? SynapsePaper.creaseShadow(colors.surface, colors);

    final content = preview != null
        ? _NotePreviewContent(
            title: widget.title,
            preview: preview,
            ink: tone?.ink ?? colors.onSurface,
            onTap: widget.onTap,
            snippet: widget.snippet,
            caption: widget.caption,
          )
        : ListTile(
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
            onLongPress: widget.onLongPressRecognized ?? widget.onLongPress,
          );

    return MergeSemantics(
      child: Semantics(
        value: _active?.labelIn(context.l10n),
        hint: widget.semanticsHint,

        onTap: widget.onTap,

        onLongPress: widget.onLongPressRecognized ?? widget.onLongPress,

        customSemanticsActions: {
          for (final action in _actions)
            _actionNames(context.l10n)[action]!: () => _run(action),
        },
        child: Padding(
          padding: const EdgeInsets.only(bottom: SynapseSpacing.sm),

          child: Stack(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RawGestureDetector(
                    key: noteCardGestureKey,
                    behavior: HitTestBehavior.deferToChild,
                    excludeFromSemantics: true,
                    gestures: widget.foldEnabled
                        ? <Type, GestureRecognizerFactory>{
                            LongPressGestureRecognizer:
                                GestureRecognizerFactoryWithHandlers<
                                  LongPressGestureRecognizer
                                >(
                                  () => LongPressGestureRecognizer(
                                    duration: SynapseMotion.foldArm,
                                  ),
                                  (recognizer) {
                                    recognizer.onLongPressStart = _arm;
                                    recognizer.onLongPressMoveUpdate = (
                                      details,
                                    ) => _dragTo(details.localPosition);
                                    recognizer.onLongPressEnd = (_) =>
                                        _release();

                                    recognizer.onLongPressCancel = () =>
                                        _release(cancelled: true);
                                  },
                                ),
                          }
                        : const <Type, GestureRecognizerFactory>{},
                    child: CustomPaint(
                      key: _paperKey,
                      painter: NoteCardPaperPainter(
                        geometry: geometry,
                        paper: paperColor,
                        back: back,
                        crease: crease,
                        creaseShadow: creaseShadow,
                        radius: const Radius.circular(SynapseRadius.lg),
                      ),
                      child: ClipPath(
                        clipper: NoteCardPaperClipper(
                          _foldedCorner,
                          textDirection: textDirection,
                        ),

                        child: preview == null
                            ? ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: SynapsePaper.cardHeight,
                                ),
                                child: Align(heightFactor: 1, child: content),
                              )
                            : SizedBox(
                                width: double.infinity,
                                height: SynapsePaper.cardHeight,
                                child: content,
                              ),
                      ),
                    ),
                  ),

                  AnimatedSize(
                    duration: SynapseMotion.actionArea,
                    curve: Curves.easeOut,
                    alignment: Alignment.topCenter,
                    child: _revealed
                        ? Padding(
                            padding: const EdgeInsets.only(
                              top: SynapseSpacing.sm,
                            ),
                            child: NoteCardActionStrip(
                              actions: _actions,
                              active: _active,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
              if (_dragging)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _FoldOverlayPainter(
                        geometry: geometry,
                        back: back,
                        radius: const Radius.circular(SynapseRadius.lg),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  bool _isOnFold(Offset point, TextDirection textDirection) {
    final leg = SynapsePaper.restingLeg(_size);
    return textDirection == TextDirection.rtl
        ? point.dx <= leg && point.dy <= leg
        : point.dx >= _size.width - leg && point.dy <= leg;
  }

  void _arm(LongPressStartDetails details) {
    if (!mounted || _size.isEmpty) return;
    final textDirection = Directionality.of(context);

    _dispatched = false;
    _dragStart = details.localPosition;
    _foldReset.stop();
    _resetFrom = null;
    _foldedCornerAtStart =
        _foldedCorner ??
        SynapsePaper.restingCorner(_size, textDirection: textDirection);
    _armed = true;
    _movedBeyondArm = false;

    final recognized = widget.onLongPressRecognized;
    final onFold = _isOnFold(details.localPosition, textDirection);
    _selectionPress = recognized != null && !onFold;
    _recognizedLongPress = _selectionPress;
    if (_selectionPress) {
      recognized!();
    }
  }

  void _dragTo(Offset pointer) {
    if (!mounted || _size.isEmpty || !_armed) return;

    if (_selectionPress) return;
    final origin = _dragStart ?? pointer;
    final travel = pointer - origin;
    if (!_movedBeyondArm) {
      if (travel.distance <= kTouchSlop) return;
      _movedBeyondArm = true;
    }
    final next = PaperFold.forTravel(
      size: _size,
      travel: travel,
      foldedCorner: _foldedCornerAtStart,
      textDirection: Directionality.of(context),
    ).foldedCorner;
    final target = _targetAt(pointer);
    if (next == _foldedCorner && target == _active) return;
    setState(() {
      _dragging = true;
      _foldedCorner = next;
      _active = target;
    });
  }

  NoteCardAction? _targetAt(Offset pointer) {
    final actions = _actions;
    if (actions.isEmpty) return null;
    return NoteCardActionsLayout(
      width: _size.width,
      actions: actions,
      textDirection: Directionality.of(context),
    ).targetAt(
      pointer - Offset(0, _size.height + SynapseSpacing.sm),
      current: _active,
    );
  }

  void _run(NoteCardAction action) {
    switch (action) {
      case NoteCardAction.delete:
        widget.onDelete?.call();
      case NoteCardAction.share:
        widget.onShare?.call();
    }
  }

  void _release({bool cancelled = false}) {
    if (!mounted) return;
    if (!_armed && !_dragging) return;
    final action = _active;
    final longPress =
        !cancelled && _armed && !_movedBeyondArm && !_recognizedLongPress;
    setState(() {
      _armed = false;
      _movedBeyondArm = false;
      _recognizedLongPress = false;
      _selectionPress = false;
      _dragging = false;
      _active = null;
      _dragStart = null;
    });
    _startFoldReset();
    if (_dispatched) return;
    if (action != null) {
      _dispatched = true;
      _run(action);
      return;
    }
    if (longPress && widget.onLongPress != null) {
      _dispatched = true;
      widget.onLongPress!();
    }
  }

  void _startFoldReset() {
    final from = _foldedCorner;
    _foldedCornerAtStart = null;
    if (from == null) return;
    final resting = SynapsePaper.restingCorner(
      _size,
      textDirection: Directionality.of(context),
    );
    if ((from - resting).distance <= 1e-9) {
      setState(() => _foldedCorner = null);
      return;
    }
    _resetFrom = Tween<Offset>(begin: from, end: resting);
    _foldReset.forward(from: 0);
  }
}

class _NotePreviewContent extends StatelessWidget {
  const _NotePreviewContent({
    required this.title,
    required this.preview,
    required this.ink,
    required this.onTap,
    this.snippet,
    this.caption,
  });

  final String title;

  final NotePreview preview;

  final Color ink;

  final CardSnippet? snippet;

  final String? caption;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final titleStyle = SynapseNoteType.title(theme).copyWith(color: ink);
    final bodyStyle = SynapseNoteType.body(theme).copyWith(color: ink);
    final hasTitle = title.trim().isNotEmpty;
    final snippet = this.snippet;
    final caption = this.caption;

    final hasSnippet = snippet != null;
    final hasPreview = !hasSnippet && preview.blocks.isNotEmpty;

    final scaler = MediaQuery.textScalerOf(context);
    final captionStyle = bodyStyle.copyWith(
      fontSize: SynapseTypeScale.sm,
      height: SynapseTypeScale.lg / SynapseTypeScale.sm,
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,

      excludeFromSemantics: true,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          SynapseSpacing.lg,
          SynapseSpacing.lg,
          SynapseSpacing.lg,
          SynapseSpacing.md,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final titleHeight = _titleHeight(
              title: hasTitle ? title : null,
              style: titleStyle,
              width: width,
              scaler: scaler,
            );
            final captionHeight = caption == null
                ? 0.0
                : _lineHeight(captionStyle, scaler) + SynapseSpacing.xs;
            final bodyLine = _lineHeight(bodyStyle, scaler);
            final showCaption =
                caption != null &&
                constraints.maxHeight -
                        titleHeight -
                        (hasTitle ? SynapseSpacing.sm : 0) -
                        captionHeight -
                        bodyLine >=
                    0;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (hasTitle)
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: titleStyle,
                  ),
                if (hasTitle && (hasSnippet || hasPreview || caption != null))
                  const SizedBox(height: SynapseSpacing.sm),
                if (hasSnippet)
                  Expanded(
                    child: MarkedText(
                      snippet.text,
                      marks: snippet.marks,

                      replacements: [
                        for (final check in snippet.checklists)
                          MarkedTextReplacement(
                            range: check.marker,
                            child: Padding(
                              padding: const EdgeInsetsDirectional.only(
                                end: SynapseSpacing.xs,
                              ),
                              child: Icon(
                                check.checked
                                    ? LucideIcons.square_check
                                    : LucideIcons.square,
                                size: SynapseSizing.glyphSm,
                                color: check.checked
                                    ? ink
                                    : ink.withValues(
                                        alpha: SynapsePaperTone.quietInk,
                                      ),
                              ),
                            ),
                          ),
                      ],
                      style: bodyStyle,

                      markedStyle: bodyStyle.copyWith(
                        color: ink,
                        backgroundColor: ink.withValues(
                          alpha: SynapsePaperTone.markWash,
                        ),
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: noteCardSnippetLines,
                      overflow: TextOverflow.ellipsis,
                    ),
                  )
                else if (hasPreview)
                  Expanded(
                    child: NoteCardPreview(preview: preview, style: bodyStyle),
                  ),
                if (showCaption)
                  Padding(
                    padding: const EdgeInsets.only(top: SynapseSpacing.xs),
                    child: Text(
                      caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,

                      style: captionStyle,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  static double _titleHeight({
    required String? title,
    required TextStyle style,
    required double width,
    required TextScaler scaler,
  }) {
    if (title == null || width <= 0) return 0;
    final painter = TextPainter(
      text: TextSpan(text: title, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 2,
    )..layout(maxWidth: width);
    final height = painter.height;
    painter.dispose();
    return height;
  }

  static double _lineHeight(TextStyle style, TextScaler scaler) =>
      scaler.scale(SynapseNoteType.lineHeight(style));
}

class NoteCardPaperClipper extends CustomClipper<Path> {
  const NoteCardPaperClipper(
    this.foldedCorner, {
    this.textDirection = TextDirection.ltr,
  });

  final Offset? foldedCorner;

  final TextDirection textDirection;

  @override
  Path getClip(Size size) => PaperFold(
    size: size,
    foldedCorner:
        foldedCorner ??
        SynapsePaper.restingCorner(size, textDirection: textDirection),
    textDirection: textDirection,
  ).bodyPath(const Radius.circular(SynapseRadius.lg));

  @override
  bool shouldReclip(NoteCardPaperClipper oldClipper) =>
      oldClipper.foldedCorner != foldedCorner ||
      oldClipper.textDirection != textDirection;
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
    canvas.clipRect(Offset.zero & size);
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
      oldDelegate.geometry.foldedCorner != geometry.foldedCorner ||
      oldDelegate.geometry.size != geometry.size ||
      oldDelegate.geometry.textDirection != geometry.textDirection ||
      oldDelegate.paper != paper ||
      oldDelegate.back != back ||
      oldDelegate.crease != crease ||
      oldDelegate.creaseShadow != creaseShadow ||
      oldDelegate.radius != radius;
}

class _FoldOverlayPainter extends CustomPainter {
  const _FoldOverlayPainter({
    required this.geometry,
    required this.back,
    required this.radius,
  });

  final PaperFold geometry;

  final Color back;

  final Radius radius;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(
      Rect.fromLTRB(0, geometry.size.height, size.width, size.height),
    );
    canvas.drawPath(geometry.flapPath(radius), Paint()..color = back);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FoldOverlayPainter oldDelegate) =>
      oldDelegate.geometry.foldedCorner != geometry.foldedCorner ||
      oldDelegate.geometry.size != geometry.size ||
      oldDelegate.geometry.textDirection != geometry.textDirection ||
      oldDelegate.back != back ||
      oldDelegate.radius != radius;
}
