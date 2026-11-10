library;

import '../../l10n/l10n.dart';
import '../tokens/color_tokens.dart';
import '../tokens/motion.dart';
import '../tokens/scales.dart';
import '../tokens/state_layers.dart';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

const double noteSelectionIndicatorSize = SynapseSizing.selectionIndicator;

const double noteSelectionIndicatorTarget = SynapseSizing.tapTargetMin;

class NoteSelectionIndicator extends StatelessWidget {
  const NoteSelectionIndicator({
    required this.selected,
    required this.ink,
    required this.onTap,
    super.key,
  });

  final bool selected;

  final Color ink;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.synapseColors;
    return Semantics(
      button: true,
      label: selected
          ? context.l10n.designDeselectNote
          : context.l10n.designSelectNote,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: noteSelectionIndicatorTarget,
          height: noteSelectionIndicatorTarget,
          child: Center(
            child: AnimatedSwitcher(
              duration: SynapseMotion.selection,
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: selected
                  ? _SelectedDisc(
                      key: const ValueKey('selected'),
                      colors: colors,
                    )
                  : _UnselectedDisc(
                      key: const ValueKey('unselected'),
                      ink: ink,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectedDisc extends StatelessWidget {
  const _SelectedDisc({required this.colors, super.key});

  final SynapseColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: noteSelectionIndicatorSize,
      height: noteSelectionIndicatorSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colors.surface,
        border: Border.all(
          color: colors.onSurface,
          width: SynapseSizing.selectionIndicatorRing,
        ),
      ),
      child: Icon(
        LucideIcons.check,
        size: SynapseSizing.selectionIndicatorGlyph,
        color: colors.onSurface,
      ),
    );
  }
}

class _UnselectedDisc extends StatelessWidget {
  const _UnselectedDisc({required this.ink, super.key});

  final Color ink;

  @override
  Widget build(BuildContext context) {
    final gray = ink;
    return Container(
      width: noteSelectionIndicatorSize,
      height: noteSelectionIndicatorSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: gray.withValues(alpha: SynapseStateLayers.selectionOuter),
        border: Border.all(
          color: gray.withValues(alpha: SynapseStateLayers.selectionRing),
          width: SynapseSizing.selectionIndicatorRing,
        ),
      ),
      child: Center(
        child: Container(
          width: SynapseSizing.selectionIndicatorInner,
          height: SynapseSizing.selectionIndicatorInner,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: gray.withValues(alpha: SynapseStateLayers.selectionFill),
            border: Border.all(
              color: gray.withValues(
                alpha: SynapseStateLayers.selectionInnerRing,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
