library;

import 'package:flutter/material.dart';

import '../tokens/color_tokens.dart';
import '../tokens/scales.dart';

enum NoticeTone { info, success, error }

class InlineNotice extends StatelessWidget {
  const InlineNotice({
    required this.message,
    this.tone = NoticeTone.info,
    this.icon,
    super.key,
  });

  final String message;

  final NoticeTone tone;

  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;

    final (Color colour, IconData defaultIcon) = switch (tone) {
      NoticeTone.info => (colors.onSurfaceVariant, Icons.info_outline),
      NoticeTone.success => (colors.primary, Icons.check_circle_outline),
      NoticeTone.error => (colors.error, Icons.error_outline),
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon ?? defaultIcon, size: SynapseSizing.glyphSm, color: colour),
        const SizedBox(width: SynapseSpacing.sm),
        Expanded(
          child: Text(
            message,
            style: theme.textTheme.labelSmall?.copyWith(color: colour),
          ),
        ),
      ],
    );
  }
}
