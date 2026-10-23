library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import '../tokens/color_tokens.dart';
import '../tokens/scales.dart';
import 'citation_chip.dart';

enum AnswerVerdict { cited, uncited, ungrounded, refusal }

@immutable
class AnswerSource {
  const AnswerSource({
    required this.marker,
    required this.title,
    this.sourceId,
    this.excerpt = '',
    this.metadata,
    this.subtitle,
    this.onTap,
  });

  final int? marker;

  final String title;

  final String? sourceId;

  final String excerpt;

  final String? metadata;

  final String? subtitle;

  final VoidCallback? onTap;
}

class AnswerSourceCard extends StatelessWidget {
  const AnswerSourceCard({
    required this.source,
    this.supportsAnswer = false,
    super.key,
  });

  final AnswerSource source;

  final bool supportsAnswer;

  static const int excerptLines = 3;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;
    final marker = source.marker;
    final metadata = source.metadata;
    final subtitle = source.subtitle;

    return MergeSemantics(
      child: Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: colors.surface,
        surfaceTintColor: colors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(
            Radius.circular(SynapseRadius.md),
          ),
        ),
        child: InkWell(
          onTap: source.onTap,
          child: Padding(
            padding: const EdgeInsets.all(SynapseSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        source.title,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    if (marker != null) ...[
                      const SizedBox(width: SynapseSpacing.sm),
                      CitationChip(marker: marker),
                    ],
                  ],
                ),
                if (metadata != null) ...[
                  const SizedBox(height: SynapseSpacing.xs),
                  Text(
                    metadata,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
                if (source.excerpt.isNotEmpty) ...[
                  const SizedBox(height: SynapseSpacing.md),
                  Text(
                    source.excerpt,
                    maxLines: excerptLines,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
                if (supportsAnswer) ...[
                  const SizedBox(height: SynapseSpacing.md),
                  Text(
                    'Supports the answer',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ] else if (subtitle != null) ...[
                  const SizedBox(height: SynapseSpacing.md),
                  Text(
                    subtitle,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AnswerText extends StatelessWidget {
  const AnswerText({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true,
      child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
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
    this.rejectedMarkers = const <int>[],
    this.sources = const <AnswerSource>[],
    this.isStreaming = false,
    this.otherSourceCount = 0,
    this.onViewOtherSources,
    super.key,
  });

  final String text;

  final AnswerVerdict verdict;

  final List<int> rejectedMarkers;

  final List<AnswerSource> sources;

  final bool isStreaming;

  final int otherSourceCount;

  final VoidCallback? onViewOtherSources;

  bool get isSourced => verdict == AnswerVerdict.cited && !isStreaming;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;
    final cited = <AnswerSource>[
      for (final source in sources)
        if (source.marker != null) source,
    ];
    final noteCount = _citedNoteCount(cited);
    final answer = text.isEmpty && isStreaming ? 'Thinking…' : text;

    if (verdict == AnswerVerdict.refusal && !isStreaming) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Answer', style: theme.textTheme.titleMedium),
          const SizedBox(height: SynapseSpacing.sm),
          const AnswerRefusalNotice(),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Answer', style: theme.textTheme.titleMedium),
        const SizedBox(height: SynapseSpacing.sm),
        AnswerText(text: answer),
        if (isStreaming) ...[
          const SizedBox(height: SynapseSpacing.md),
          const LinearProgressIndicator(),
        ] else if (isSourced) ...[
          const SizedBox(height: SynapseSpacing.sm),
          Text(
            'Based on information in your notes.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ] else ...[
          const SizedBox(height: SynapseSpacing.md),
          AnswerUnsourcedNotice(rejectedMarkers: rejectedMarkers),
        ],
        if (!isStreaming) ...[
          const SizedBox(height: SynapseSpacing.xl),
          Text('Sources', style: theme.textTheme.titleSmall),
          const SizedBox(height: SynapseSpacing.sm),
          if (!isSourced || cited.isEmpty) ...[
            Text(
              'No notes were cited by this answer.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            if (onViewOtherSources != null) ...[
              const SizedBox(height: SynapseSpacing.xs),
              _otherSourcesAction(context),
            ],
          ] else ...[
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: SynapseSpacing.sm,
              runSpacing: SynapseSpacing.xs,
              children: [
                Text(
                  _citedLabel(noteCount, cited.length),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                if (onViewOtherSources != null) _otherSourcesAction(context),
              ],
            ),
            const SizedBox(height: SynapseSpacing.md),
            for (var index = 0; index < cited.length; index++) ...[
              if (index > 0) const SizedBox(height: SynapseSpacing.md),
              AnswerSourceCard(source: cited[index], supportsAnswer: true),
            ],
          ],
        ],
      ],
    );
  }

  int _citedNoteCount(List<AnswerSource> cited) {
    final identified = <String>{};
    var unidentified = 0;
    for (final source in cited) {
      final id = source.sourceId;
      if (id == null) {
        unidentified++;
      } else {
        identified.add(id);
      }
    }
    return identified.length + unidentified;
  }

  String _citedLabel(int notes, int passages) {
    final count = '$notes cited note${notes == 1 ? '' : 's'}';
    if (passages == notes) return count;
    return '$count · $passages passage${passages == 1 ? '' : 's'}';
  }

  Widget _otherSourcesAction(BuildContext context) {
    final theme = Theme.of(context);
    return TextButton(
      onPressed: onViewOtherSources,
      style: TextButton.styleFrom(
        minimumSize: const Size(0, SynapseSizing.tapTargetMin),
        padding: const EdgeInsets.symmetric(horizontal: SynapseSpacing.xs),
        textStyle: theme.textTheme.labelMedium,
        alignment: AlignmentDirectional.centerStart,
      ),
      child: Text(_otherSourcesLabel(otherSourceCount)),
    );
  }

  String _otherSourcesLabel(int count) {
    if (count <= 0) return 'View other retrieved notes';
    return 'View $count other retrieved note${count == 1 ? '' : 's'}';
  }
}
