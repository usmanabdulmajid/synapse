library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import '../tokens/color_tokens.dart';
import '../tokens/motion.dart';
import '../tokens/scales.dart';

enum NoteCardAction {
  delete('Delete', LucideIcons.trash, ColorRole.error, ColorRole.onError),

  share('Share', LucideIcons.share, ColorRole.primary, ColorRole.onPrimary);

  const NoteCardAction(this.label, this.icon, this.fill, this.onFill);

  final String label;

  final IconData icon;

  final ColorRole fill;

  final ColorRole onFill;
}

Key noteCardActionKey(NoteCardAction action) =>
    ValueKey<String>('note-card-action-${action.name}');

const Key noteCardActionStripKey = Key('note-card-action-strip');

@immutable
final class NoteCardActionsLayout {
  const NoteCardActionsLayout({required this.width, required this.actions});

  static const int slots = 3;

  static const double gap = SynapseSpacing.lg;

  static const double hysteresis = SynapseSpacing.xs;

  final double width;

  final List<NoteCardAction> actions;

  static double diameterFor(double width) {
    final room = (width - gap * (slots - 1)) / slots;
    return room < SynapseSizing.controlLg ? room : SynapseSizing.controlLg;
  }

  double get diameter => diameterFor(width);

  double get _groupWidth =>
      actions.length * diameter + (actions.length - 1) * gap;

  double get _left => (width - _groupWidth) / 2;

  Rect circleOf(NoteCardAction action) {
    final index = actions.indexOf(action);
    return Rect.fromLTWH(
      _left + index * (diameter + gap),
      0,
      diameter,
      diameter,
    );
  }

  ({double start, double end}) regionOf(NoteCardAction action) {
    final index = actions.indexOf(action);
    final centre = circleOf(action).center.dx;
    final left = index == 0
        ? 0.0
        : (centre + circleOf(actions[index - 1]).center.dx) / 2;
    final right = index == actions.length - 1
        ? width
        : (centre + circleOf(actions[index + 1]).center.dx) / 2;
    return (start: left, end: right);
  }

  NoteCardAction? targetAt(Offset pointer, {NoteCardAction? current}) {
    if (actions.isEmpty || pointer.dy < 0) return null;
    if (current != null && actions.contains(current)) {
      final held = regionOf(current);
      if (pointer.dx >= held.start - hysteresis &&
          pointer.dx <= held.end + hysteresis) {
        return current;
      }
    }
    for (final action in actions) {
      final band = regionOf(action);
      if (pointer.dx >= band.start && pointer.dx <= band.end) return action;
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
        );
        return Row(
          key: noteCardActionStripKey,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final action in actions) ...[
              if (action != actions.first)
                const SizedBox(width: NoteCardActionsLayout.gap),
              NoteCardActionTarget(
                key: noteCardActionKey(action),
                action: action,
                active: active == action,
                diameter: layout.diameter,
              ),
            ],
          ],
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

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: SynapseMotion.highlight,
          curve: Curves.easeOut,
          width: diameter,
          height: diameter,
          decoration: BoxDecoration(shape: BoxShape.circle, color: fill),
          child: Icon(action.icon, size: SynapseSizing.glyphMd, color: ink),
        ),
        const SizedBox(height: SynapseSpacing.xs),
        AnimatedOpacity(
          opacity: active ? 1 : 0,
          duration: SynapseMotion.highlight,
          curve: Curves.easeOut,
          child: ExcludeSemantics(
            child: Text(
              action.label,
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: theme.textTheme.labelSmall,
            ),
          ),
        ),
      ],
    );
  }
}
