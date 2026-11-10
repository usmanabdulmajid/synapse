library;

import '../../l10n/l10n.dart';
import '../tokens/color_tokens.dart';
import '../tokens/scales.dart';

import 'package:flutter/material.dart';

class CitationChip extends StatelessWidget {
  const CitationChip({
    required this.marker,
    this.background,
    this.foreground,
    this.radius = SynapseRadius.xl,
    super.key,
  });

  final int? marker;

  final Color? background;

  final Color? foreground;

  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = context.synapseColors;
    final theme = Theme.of(context);
    final marker = this.marker;
    final chipForeground = foreground ?? colors.onPrimaryContainer;

    return Semantics(
      label: marker == null
          ? context.l10n.designCited
          : context.l10n.designCitationLabel(marker),
      child: ExcludeSemantics(
        child: CircleAvatar(
          radius: radius,
          backgroundColor: background ?? colors.primaryContainer,
          foregroundColor: chipForeground,
          child: Text(
            marker == null ? '–' : '$marker',
            style: foreground == null
                ? theme.textTheme.labelSmall
                : theme.textTheme.labelSmall?.copyWith(color: foreground),
          ),
        ),
      ),
    );
  }
}
