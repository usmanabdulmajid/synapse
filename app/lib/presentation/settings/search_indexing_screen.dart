library;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/destinations.dart';
import '../../design/design.dart';
import '../../injection.dart';
import '../../l10n/failure_text.dart';
import '../../l10n/l10n.dart';
import '../notebook/notes_providers.dart';
import 'settings_page.dart';
import 'settings_rows.dart';

@RoutePage()
class SearchIndexingScreen extends ConsumerStatefulWidget {
  const SearchIndexingScreen({super.key});

  @override
  ConsumerState<SearchIndexingScreen> createState() =>
      _SearchIndexingScreenState();
}

class _SearchIndexingScreenState extends ConsumerState<SearchIndexingScreen> {
  bool _busy = false;
  String? _message;
  bool _isError = false;

  Future<void> _indexNow() async {
    final l10n = context.l10n;
    setState(() {
      _busy = true;
      _message = null;
      _isError = false;
    });
    try {
      final result = await ref.read(noteIndexerProvider).indexPending();
      final summary = result.valueOrNull;
      ref.invalidate(pendingIndexCountProvider);
      if (!mounted) return;

      if (summary == null) {
        setState(() {
          _isError = true;
          _message = result.failureOrNull == null
              ? l10n.errorIndexingFailed
              : failureMessage(l10n, result.failureOrNull!);
        });
        return;
      }
      setState(() {
        _isError = false;
        _message = summary.embedded == 0
            ? context.l10n.settingsNothingWaitingIndexed
            : _indexedSummary(
                context.l10n,
                embedded: summary.embedded,
                remaining: summary.remaining,
                complete: summary.isComplete,
              );
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SettingsPage(
      title: destinationTitle(context.l10n, const SearchIndexingDestination()),
      children: [
        Text(
          context.l10n.settingsNewNotesAreSearchableByKeyword,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: SynapseSpacing.xxl),
        SettingsSection(
          title: context.l10n.settingsIndexStatus,
          children: [_IndexStatusRow()],
        ),
        const SizedBox(height: SynapseSpacing.xl),
        SettingsSection(
          title: context.l10n.settingsIndexing,
          children: [
            SettingsRow(
              icon: LucideIcons.zap,
              title: context.l10n.settingsIndexNow,
              subtitle: context.l10n.settingsEmbedAnythingStillWaiting,
              showChevron: false,
              onTap: _busy ? null : _indexNow,
              trailing: _busy ? const SettingsSpinner() : null,
            ),
          ],
        ),
        if (_message case final message?) ...[
          const SizedBox(height: SynapseSpacing.md),
          InlineNotice(
            message: message,
            tone: _isError ? NoticeTone.error : NoticeTone.success,
          ),
        ],
      ],
    );
  }
}

String _indexedSummary(
  AppLocalizations l10n, {
  required int embedded,
  required int remaining,
  required bool complete,
}) {
  final indexed = l10n.settingsIndexedPassages(embedded);
  if (complete) return indexed;
  return '$indexed ${l10n.settingsIndexedRemaining(remaining)}';
}

class _IndexStatusRow extends ConsumerWidget {
  const _IndexStatusRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingIndexCountProvider);

    if (pending.hasError) {
      return SettingsRow(
        icon: LucideIcons.circle_alert,
        title: context.l10n.settingsIndexStatusUnavailable,
        subtitle: errorMessage(context.l10n, pending.error),
        tone: SettingsRowTone.destructive,
        showChevron: false,
      );
    }

    final count = pending.value;
    if (count == null) {
      return SettingsRow(
        icon: LucideIcons.clock,
        title: context.l10n.settingsCheckingIndex,
        showChevron: false,
      );
    }
    if (count == 0) {
      return SettingsRow(
        icon: LucideIcons.circle_check,
        title: context.l10n.settingsEveryPassageIndexed,
        subtitle: context.l10n.settingsSearchMatchesWordsMeaning,
        showChevron: false,
      );
    }
    return SettingsRow(
      icon: LucideIcons.clock,
      title: context.l10n.settingsPendingIndexTitle(count),
      subtitle: context.l10n.settingsTheyAreAlreadySearchableByKeyword,
      showChevron: false,
    );
  }
}
