library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import '../tokens/color_tokens.dart';
import '../tokens/note_type.dart';
import '../tokens/paper_palette.dart';
import '../tokens/scales.dart';
import 'citation_chip.dart';

enum AnswerVerdict { cited, uncited, ungrounded, refusal }

@immutable
class AnswerSource {
  const AnswerSource({
    required this.marker,
    required this.title,
    this.sourceId,
    this.paper,
    this.excerpt = '',
    this.metadata,
    this.subtitle,
    this.onTap,
  });

  final int? marker;

  final String title;

  final String? sourceId;

  final String? paper;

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
    final tone = SynapsePaperTone.byId(source.paper);
    final marker = source.marker;
    final metadata = source.metadata;
    final subtitle = source.subtitle;
    final status = supportsAnswer ? 'Cited note' : 'Retrieved note';
    final statusLine = metadata == null ? status : '$status · $metadata';
    final quietStyle = theme.textTheme.labelSmall?.copyWith(
      color: tone.mutedInk,
    );
    final openStyle = theme.textTheme.labelSmall?.copyWith(
      color: tone.mutedInk,
      fontWeight: FontWeight.w600,
    );

    return MergeSemantics(
      child: Material(
        color: tone.paper,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(
            Radius.circular(SynapseRadius.xxl),
          ),
          side: BorderSide(color: tone.border),
        ),
        child: InkWell(
          onTap: source.onTap,
          child: Padding(
            padding: const EdgeInsets.all(SynapseSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        source.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: SynapseNoteType.title(theme)
                            .copyWith(color: tone.ink),
                      ),
                    ),
                    if (marker != null) ...[
                      const SizedBox(width: SynapseSpacing.sm),
                      CitationChip(
                        marker: marker,
                        background: tone.ink,
                        foreground: tone.paper,
                        radius: SynapseRadius.lg,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: SynapseSpacing.xs),
                Text(
                  statusLine,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: quietStyle,
                ),
                if (source.excerpt.isNotEmpty) ...[
                  const SizedBox(height: SynapseSpacing.md),
                  Text(
                    source.excerpt,
                    maxLines: excerptLines,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tone.ink,
                      height: SynapseNoteType.bodyLineHeight,
                    ),
                  ),
                ],
                if (!supportsAnswer && subtitle != null) ...[
                  const SizedBox(height: SynapseSpacing.xs),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: quietStyle,
                  ),
                ],
                if (source.onTap != null) ...[
                  const SizedBox(height: SynapseSpacing.md),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Open note', style: openStyle),
                      const SizedBox(width: SynapseSpacing.xs),
                      Icon(
                        LucideIcons.arrow_up_right,
                        size: SynapseSizing.glyphSm,
                        color: tone.mutedInk,
                      ),
                    ],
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
  const AnswerText({
    required this.text,
    this.sources = const <AnswerSource>[],
    super.key,
  });

  final String text;

  final List<AnswerSource> sources;

  static final RegExp _markerPattern = RegExp(r'\[([0-9][0-9,\s]*)\]');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;
    final style = theme.textTheme.bodyLarge?.copyWith(
      color: colors.onCanvas,
      height: SynapseNoteType.bodyLineHeight,
    );

    if (sources.isEmpty || text.isEmpty) {
      return Semantics(
        container: true,
        liveRegion: true,
        child: Text(text, style: style),
      );
    }

    final byMarker = <int, AnswerSource>{};
    for (final source in sources) {
      final marker = source.marker;
      if (marker != null) byMarker[marker] = source;
    }
    final paragraphs = text.split(RegExp(r'\n\s*\n'));

    return Semantics(
      container: true,
      liveRegion: true,
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < paragraphs.length; index++) ...[
            if (index > 0) const SizedBox(height: SynapseSpacing.md),
            Text.rich(
              TextSpan(
                style: style,
                children: _spansFor(paragraphs[index], byMarker),
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<InlineSpan> _spansFor(
    String paragraph,
    Map<int, AnswerSource> byMarker,
  ) {
    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final match in _markerPattern.allMatches(paragraph)) {
      final raw = match.group(1) ?? '';
      final markers = <int>[];
      for (final part in raw.split(',')) {
        final marker = int.tryParse(part.trim());
        if (marker != null) markers.add(marker);
      }
      final cited = <AnswerSource>[];
      for (final marker in markers) {
        final source = byMarker[marker];
        if (source != null) cited.add(source);
      }

      if (markers.isEmpty || cited.length != markers.length) continue;

      if (match.start > cursor) {
        spans.add(TextSpan(text: paragraph.substring(cursor, match.start)));
      }
      for (var index = 0; index < cited.length; index++) {
        if (index > 0) spans.add(const TextSpan(text: ' '));
        final source = cited[index];
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: CitationMarker(marker: markers[index], onTap: source.onTap),
          ),
        );
      }
      cursor = match.end;
    }
    if (cursor < paragraph.length) {
      spans.add(TextSpan(text: paragraph.substring(cursor)));
    }
    return spans;
  }
}

class CitationMarker extends StatelessWidget {
  const CitationMarker({required this.marker, this.onTap, super.key});

  final int marker;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;

    return Semantics(
      label: 'Citation $marker',
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: SynapseSpacing.xs),
            child: Container(
              constraints: const BoxConstraints(
                minWidth: SynapseSizing.glyphSm,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: SynapseSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: const BorderRadius.all(
                  Radius.circular(SynapseRadius.full),
                ),
              ),
              child: Text(
                '$marker',
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onPrimaryContainer,
                  fontSize: SynapseTypeScale.xs,
                ),
              ),
            ),
          ),
        ),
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

    final otherAction = onViewOtherSources == null
        ? null
        : _otherSourcesAction(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Answer', style: theme.textTheme.titleMedium),
        const SizedBox(height: SynapseSpacing.sm),
        AnswerText(text: answer, sources: isSourced ? cited : const []),
        if (isStreaming) ...[
          const SizedBox(height: SynapseSpacing.md),
          const LinearProgressIndicator(),
        ] else if (isSourced) ...[
          const SizedBox(height: SynapseSpacing.sm),
          Row(
            children: [
              Icon(
                LucideIcons.circle_check,
                size: SynapseSizing.glyphSm,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(width: SynapseSpacing.xs),
              Expanded(
                child: Text(
                  'Based on information in your notes.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ] else ...[
          const SizedBox(height: SynapseSpacing.md),
          AnswerUnsourcedNotice(rejectedMarkers: rejectedMarkers),
        ],
        if (!isStreaming) ...[
          const SizedBox(height: SynapseSpacing.xl),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: SynapseSpacing.xs,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Sources', style: theme.textTheme.titleSmall),
                  if (isSourced && cited.isNotEmpty) ...[
                    const SizedBox(width: SynapseSpacing.sm),
                    Text(
                      _citedLabel(noteCount, cited.length),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
              ?otherAction,
            ],
          ),
          const SizedBox(height: SynapseSpacing.sm),
          if (!isSourced || cited.isEmpty)
            Text(
              'No notes were cited by this answer.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            )
          else ...[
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
    final colors = context.synapseColors;
    return TextButton(
      onPressed: onViewOtherSources,
      style: TextButton.styleFrom(
        minimumSize: const Size(0, SynapseSizing.tapTargetMin),
        padding: const EdgeInsets.symmetric(horizontal: SynapseSpacing.xs),
        foregroundColor: colors.onSurfaceVariant,
        textStyle: theme.textTheme.labelSmall,
        alignment: AlignmentDirectional.centerStart,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_otherSourcesLabel(otherSourceCount)),
          const SizedBox(width: SynapseSpacing.xs),
          const Icon(LucideIcons.chevron_right, size: SynapseSizing.glyphSm),
        ],
      ),
    );
  }

  String _otherSourcesLabel(int count) {
    if (count <= 0) return 'View other retrieved notes';
    return 'View $count other retrieved note${count == 1 ? '' : 's'}';
  }
}
