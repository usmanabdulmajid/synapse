library;

import 'package:flutter/material.dart';

import '../tokens/color_tokens.dart';
import '../tokens/scales.dart';
import 'citation_chip.dart';
import 'markdown_text.dart';

class NoteCard extends StatelessWidget {
  const NoteCard({
    required this.title,
    this.subtitle,
    this.citation,
    this.onTap,
    this.onLongPress,
    super.key,
  });

  final String title;

  final String? subtitle;

  final CitationChip? citation;

  final VoidCallback? onTap;

  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;
    final subtitle = this.subtitle;

    return MergeSemantics(
      child: Card(
        margin: const EdgeInsets.only(bottom: SynapseSpacing.sm),

        color: colors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(SynapseRadius.lg)),
        ),
        child: ListTile(
          leading: citation,
          title: Text(
            title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
          ),
          subtitle: subtitle == null
              ? null
              : MarkdownText(subtitle, style: theme.textTheme.labelSmall),
          onTap: onTap,
          onLongPress: onLongPress,
        ),
      ),
    );
  }
}
