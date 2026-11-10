library;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:lottie/lottie.dart';

import '../../l10n/l10n.dart';
import '../tokens/color_tokens.dart';
import '../tokens/lottie.dart';
import '../tokens/motion.dart';
import '../tokens/scales.dart';

enum NoteCardAction {
  delete(
    LucideIcons.trash,
    ColorRole.error,
    ColorRole.onError,
    SynapseLottie.trash,
  ),

  share(
    LucideIcons.share,
    ColorRole.primary,
    ColorRole.onPrimary,
    SynapseLottie.share,
  );

  const NoteCardAction(this.icon, this.fill, this.onFill, this.artwork);

  String labelIn(AppLocalizations l10n) => switch (this) {
    NoteCardAction.delete => l10n.actionDelete,
    NoteCardAction.share => l10n.designShare,
  };

  final IconData icon;

  final ColorRole fill;

  final ColorRole onFill;

  final LottieArtwork artwork;
}

Key noteCardActionKey(NoteCardAction action) =>
    ValueKey<String>('note-card-action-${action.name}');

const Key noteCardActionStripKey = Key('note-card-action-strip');

@immutable
final class NoteCardActionsLayout {
  const NoteCardActionsLayout({
    required this.width,
    required this.actions,
    required this.textDirection,
  });

  static const int slots = 3;

  static const double gap = SynapseSpacing.lg;

  static const double inset = SynapseSpacing.huge;

  static const double hysteresis = SynapseSpacing.xs;

  final double width;

  final TextDirection textDirection;

  final List<NoteCardAction> actions;

  static double diameterFor(double width) {
    final room = (width - gap * (slots - 1)) / slots;
    return room < SynapseSizing.controlLg ? room : SynapseSizing.controlLg;
  }

  double get diameter => diameterFor(width);

  double get _spacingBetween {
    final count = actions.length;
    if (count <= 1) return 0;
    return (width - 2 * inset - count * diameter) / (count - 1);
  }

  Rect circleOf(NoteCardAction action) {
    final index = actions.indexOf(action);
    final fromStart = inset + index * (diameter + _spacingBetween);
    final left = switch (textDirection) {
      TextDirection.rtl => width - fromStart - diameter,
      TextDirection.ltr => fromStart,
    };
    return Rect.fromLTWH(left, 0, diameter, diameter);
  }

  NoteCardAction? targetAt(Offset pointer, {NoteCardAction? current}) {
    if (actions.isEmpty || pointer.dy < 0) return null;
    if (current != null && actions.contains(current)) {
      if (circleOf(current).inflate(hysteresis).contains(pointer)) {
        return current;
      }
    }
    for (final action in actions) {
      if (circleOf(action).contains(pointer)) return action;
    }
    return null;
  }
}

class NoteCardActionStrip extends StatelessWidget {
  const NoteCardActionStrip({
    required this.actions,
    required this.active,
    super.key,
  });

  final List<NoteCardAction> actions;

  final NoteCardAction? active;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = NoteCardActionsLayout(
          width: constraints.maxWidth,
          actions: actions,
          textDirection: Directionality.of(context),
        );
        return Padding(
          key: noteCardActionStripKey,
          padding: const EdgeInsets.symmetric(
            horizontal: NoteCardActionsLayout.inset,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (final action in actions)
                NoteCardActionTarget(
                  key: noteCardActionKey(action),
                  action: action,
                  active: active == action,
                  diameter: layout.diameter,
                ),
            ],
          ),
        );
      },
    );
  }
}

class NoteCardActionTarget extends StatelessWidget {
  const NoteCardActionTarget({
    required this.action,
    required this.active,
    required this.diameter,
    super.key,
  });

  final NoteCardAction action;

  final bool active;

  final double diameter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;

    final fill = active ? colors.resolve(action.fill) : colors.surfaceSoft;
    final ink = active
        ? colors.resolve(action.onFill)
        : colors.onSurfaceVariant;
    final glyph = Icon(action.icon, size: SynapseSizing.glyphMd, color: ink);

    return SizedBox(
      width: diameter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: SynapseMotion.highlight,
            curve: Curves.easeOut,
            width: diameter,
            height: diameter,
            decoration: BoxDecoration(shape: BoxShape.circle, color: fill),

            clipBehavior: Clip.antiAlias,
            child: active
                ? ColorFiltered(
                    colorFilter: ColorFilter.mode(ink, BlendMode.srcIn),
                    child: NoteCardActionAnimation(
                      action: action,

                      fallback: glyph,
                    ),
                  )
                : glyph,
          ),
          const SizedBox(height: SynapseSpacing.xs),

          OverflowBox(
            maxWidth: double.infinity,
            fit: OverflowBoxFit.deferToChild,
            alignment: Alignment.topCenter,
            child: AnimatedOpacity(
              opacity: active ? 1 : 0,
              duration: SynapseMotion.highlight,
              curve: Curves.easeOut,
              child: ExcludeSemantics(
                child: Text(
                  action.labelIn(context.l10n),
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: theme.textTheme.labelSmall,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class NoteCardActionAnimation extends StatefulWidget {
  const NoteCardActionAnimation({
    required this.action,
    required this.fallback,
    super.key,
  });

  final NoteCardAction action;

  final Widget fallback;

  @override
  State<NoteCardActionAnimation> createState() =>
      _NoteCardActionAnimationState();
}

class _NoteCardActionAnimationState extends State<NoteCardActionAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _playback = AnimationController(vsync: this);

  @override
  void dispose() {
    _playback.dispose();
    super.dispose();
  }

  void _loaded(LottieComposition composition) {
    if (!mounted) return;

    _playback.duration = composition.duration;
    _playback.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final artwork = widget.action.artwork;
    return OverflowBox(
      alignment: Alignment.center,

      minWidth: 0,
      minHeight: 0,
      maxWidth: double.infinity,
      maxHeight: double.infinity,
      child: Transform.translate(
        offset: -artwork.centring,
        child: Lottie.asset(
          artwork.asset,
          controller: _playback,
          animate: false,
          repeat: false,
          width: artwork.drawSize.width,
          height: artwork.drawSize.height,
          onLoaded: _loaded,
          frameBuilder: (context, child, composition) =>
              composition == null ? widget.fallback : child,
        ),
      ),
    );
  }
}
