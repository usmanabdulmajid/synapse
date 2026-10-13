library;

import 'package:flutter/material.dart';

import '../tokens/color_tokens.dart';
import '../tokens/scales.dart';

class CitationChip extends StatelessWidget {
  const CitationChip({required this.marker, super.key});

  final int? marker;

  @override
  Widget build(BuildContext context) {
    final colors = context.synapseColors;
    final theme = Theme.of(context);
    final marker = this.marker;

    return Semantics(
      label: marker == null ? 'Not cited' : 'Citation $marker',
      child: ExcludeSemantics(
        child: CircleAvatar(
          radius: SynapseRadius.xl,
          backgroundColor: colors.primaryContainer,
          foregroundColor: colors.onPrimaryContainer,
          child: Text(
            marker == null ? '–' : '$marker',
            style: theme.textTheme.labelSmall,
          ),
        ),
      ),
    );
  }
}
