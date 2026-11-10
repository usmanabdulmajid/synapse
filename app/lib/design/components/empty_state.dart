library;

import 'package:flutter/material.dart';

import '../tokens/color_tokens.dart';
import '../tokens/scales.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.ink,
    super.key,
  });

  final IconData icon;

  final String title;

  final String message;

  final Widget? action;

  final Color? ink;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;
    final titleColour = ink;
    final bodyColour = ink ?? colors.onSurfaceVariant;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: SynapseSpacing.huge,
          vertical: SynapseSpacing.xxl,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: SynapseSizing.glyphLg,
                color: ink ?? colors.onSurfaceVariant,
              ),
              const SizedBox(height: SynapseSpacing.lg),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: titleColour,
                ),
              ),
              const SizedBox(height: SynapseSpacing.sm),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(color: bodyColour),
              ),
              if (action case final action?) ...[
                const SizedBox(height: SynapseSpacing.md),
                action,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
