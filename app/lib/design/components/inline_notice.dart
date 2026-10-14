library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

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
      NoticeTone.info => (colors.onSurfaceVariant, LucideIcons.info),
      NoticeTone.success => (colors.primary, LucideIcons.circle_check),
      NoticeTone.error => (colors.error, LucideIcons.circle_alert),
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
