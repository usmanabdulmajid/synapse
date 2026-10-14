library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import '../tokens/color_tokens.dart';
import '../tokens/scales.dart';
import 'citation_chip.dart';
import 'note_card.dart';

enum AnswerVerdict { cited, uncited, ungrounded, refusal }

@immutable
class AnswerSource {
  const AnswerSource({
    required this.marker,
    required this.title,
    this.subtitle,
    this.onTap,
  });

  final int? marker;

  final String title;

  final String? subtitle;

  final VoidCallback? onTap;
}

class AnswerText extends StatelessWidget {
  const AnswerText({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
    );
  }
}

class AnswerCitationSummary extends StatelessWidget {
  const AnswerCitationSummary({required this.markers, super.key});

  final List<int> markers;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;

    return MergeSemantics(
      child: Row(
        children: [
          Icon(
            LucideIcons.badge_check,
            size: SynapseSizing.glyphSm,
            color: colors.primary,
          ),
          const SizedBox(width: SynapseSpacing.sm),
          Expanded(
            child: Text(
              'Traceable to your notes',
              style: theme.textTheme.labelSmall,
            ),
          ),
          for (final marker in markers) ...[
            const SizedBox(width: SynapseSpacing.xs),
            CitationChip(marker: marker),
          ],
        ],
      ),
    );
  }
}

class AnswerUnsourcedNotice extends StatelessWidget {
  const AnswerUnsourcedNotice({
    this.rejectedMarkers = const <int>[],
    super.key,
  });

  final List<int> rejectedMarkers;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;
    final markers = rejectedMarkers;
    final isUngrounded = markers.isNotEmpty;

    final markerList = markers.map((marker) => '[$marker]').join(', ');
    final message = isUngrounded
        ? 'Part of this answer cites '
              '${markers.length == 1 ? 'a passage' : 'passages'} $markerList '
              'that ${markers.length == 1 ? 'was' : 'were'} never in the notes '
              'searched. Treat those claims as unsupported.'
        : 'This answer cites no passage, so it cannot be traced back to a note.';

    return MergeSemantics(
      child: Card(
        margin: EdgeInsets.zero,
        color: colors.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(SynapseSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                isUngrounded
                    ? LucideIcons.octagon_alert
                    : LucideIcons.circle_question_mark,
                size: SynapseSizing.glyphMd,
                color: colors.onErrorContainer,
              ),
              const SizedBox(width: SynapseSpacing.md),
              Expanded(
                child: Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onErrorContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AnswerRefusalNotice extends StatelessWidget {
  const AnswerRefusalNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(SynapseSpacing.lg),
        child: Row(
          children: [
            Icon(
              LucideIcons.search_x,
              size: SynapseSizing.glyphMd,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(width: SynapseSpacing.md),
            Expanded(
              child: Text(
                'Your notes do not answer this. Nothing was generated, '
                'because the answer would not have come from them.',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AnswerPanel extends StatelessWidget {
  const AnswerPanel({
    required this.text,
    required this.verdict,
    this.citedMarkers = const <int>[],
    this.rejectedMarkers = const <int>[],
    this.sources = const <AnswerSource>[],
    this.isStreaming = false,
    super.key,
  });

  final String text;

  final AnswerVerdict verdict;

  final List<int> citedMarkers;

  final List<int> rejectedMarkers;

  final List<AnswerSource> sources;

  final bool isStreaming;

  bool get isSourced => verdict == AnswerVerdict.cited && !isStreaming;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (verdict == AnswerVerdict.refusal && !isStreaming) {
      return const AnswerRefusalNotice();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(SynapseSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnswerText(
                  text: text.isEmpty && isStreaming ? 'Thinking…' : text,
                ),
                if (isStreaming) ...[
                  const SizedBox(height: SynapseSpacing.md),
                  const LinearProgressIndicator(),
                ] else if (isSourced) ...[
                  const SizedBox(height: SynapseSpacing.md),
                  AnswerCitationSummary(markers: citedMarkers),
                ] else if (verdict == AnswerVerdict.uncited ||
                    verdict == AnswerVerdict.ungrounded) ...[
                  const SizedBox(height: SynapseSpacing.md),
                  AnswerUnsourcedNotice(rejectedMarkers: rejectedMarkers),
                ],
              ],
            ),
          ),
        ),

        if (isSourced && sources.isNotEmpty) ...[
          const SizedBox(height: SynapseSpacing.xl),
          Text('Sources', style: theme.textTheme.titleSmall),
          const SizedBox(height: SynapseSpacing.sm),
          for (final source in sources)
            NoteCard(
              citation: CitationChip(marker: source.marker),
              title: source.title,
              subtitle: source.subtitle,
              onTap: source.onTap,
            ),
        ],
      ],
    );
  }
}
