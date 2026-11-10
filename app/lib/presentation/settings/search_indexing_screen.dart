library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:auto_route/auto_route.dart';

import '../../app/destinations.dart';
import '../../design/design.dart';
import '../../injection.dart';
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
          _message = result.failureOrNull?.userMessage ?? 'Indexing failed.';
        });
        return;
      }
      setState(() {
        _isError = false;
        _message = summary.embedded == 0
            ? 'Nothing was waiting to be indexed.'
            : 'Indexed ${summary.embedded} passage'
                  '${summary.embedded == 1 ? '' : 's'}'
                  '${summary.isComplete ? '.' : ', ${summary.remaining} remaining.'}';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SettingsPage(
      title: const SearchIndexingDestination().displayTitle,
      children: [
        Text(
          'New notes are searchable by keyword immediately. Indexing adds '
          'meaning-based search, so a passage can be found by what it says '
          'even when the words differ.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: SynapseSpacing.xxl),
        const SettingsSection(
          title: 'Index status',
          children: [_IndexStatusRow()],
        ),
        const SizedBox(height: SynapseSpacing.xl),
        SettingsSection(
          title: 'Indexing',
          children: [
            SettingsRow(
              icon: LucideIcons.zap,
              title: 'Index now',
              subtitle: 'Embed anything still waiting.',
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

class _IndexStatusRow extends ConsumerWidget {
  const _IndexStatusRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingIndexCountProvider);

    if (pending.hasError) {
      return SettingsRow(
        icon: LucideIcons.circle_alert,
        title: 'Index status unavailable',
        subtitle: 'Could not check the indexing backlog: ${pending.error}',
        tone: SettingsRowTone.destructive,
        showChevron: false,
      );
    }

    final count = pending.value;
    if (count == null) {
      return const SettingsRow(
        icon: LucideIcons.clock,
        title: 'Checking index…',
        showChevron: false,
      );
    }
    if (count == 0) {
      return const SettingsRow(
        icon: LucideIcons.circle_check,
        title: 'Every passage is indexed',
        subtitle: 'Search matches words and meaning.',
        showChevron: false,
      );
    }
    return SettingsRow(
      icon: LucideIcons.clock,
      title: '$count passage${count == 1 ? '' : 's'} still to index',
      subtitle: 'They are already searchable by keyword.',
      showChevron: false,
    );
  }
}
