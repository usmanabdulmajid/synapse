library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../injection.dart';
import '../notebook/notes_providers.dart';
import '../notebook/startup_providers.dart';

class DataControls extends ConsumerStatefulWidget {
  const DataControls({super.key});

  @override
  ConsumerState<DataControls> createState() => _DataControlsState();
}

class _DataControlsState extends ConsumerState<DataControls> {
  bool _busy = false;
  String? _message;
  bool _isError = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _message = null;
      _isError = false;
    });
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pending = ref.watch(pendingIndexCountProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Indexing', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        pending.when(
          data: (count) => Text(
            count == 0
                ? 'Every passage is indexed. Search works by keyword and by '
                      'meaning.'
                : '$count passage${count == 1 ? '' : 's'} still to index. They '
                      'are already searchable by keyword.',
            style: theme.textTheme.bodySmall,
          ),
          loading: () => const Text('Checking…'),
          error: (error, _) => Text('Could not check: $error'),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _run(_indexNow),
              icon: const Icon(Icons.bolt_outlined),
              label: const Text('Index now'),
            ),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _run(() => _loadDemo(false)),
              icon: const Icon(Icons.science_outlined),
              label: const Text('Load sample notebook'),
            ),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _run(() => _loadDemo(true)),
              icon: const Icon(Icons.restart_alt),
              label: const Text('Replace with sample'),
            ),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _run(_confirmClear),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Clear all notes'),
            ),
            if (_busy)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
          ],
        ),
        if (_message case final message?) ...[
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                _isError ? Icons.error_outline : Icons.check_circle_outline,
                size: 16,
                color: _isError ? theme.colorScheme.error : null,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: _isError ? theme.colorScheme.error : null,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Future<void> _indexNow() async {
    final result = await ref.read(noteIndexerProvider).indexPending();
    final summary = result.valueOrNull;
    ref.invalidate(pendingIndexCountProvider);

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
  }

  Future<void> _confirmClear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete every note?'),
        content: const Text(
          'This removes all notes from this device, including any sample notes. '
          'It cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete all'),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false)) return;

    final result = await ref.read(demoNotebookProvider).clearAll();
    ref.invalidate(pendingIndexCountProvider);
    ref.invalidate(demoSeedProvider);
    ref.invalidate(notesProvider);

    final removed = result.valueOrNull;
    setState(() {
      _isError = result.isErr;
      _message = removed == null
          ? result.failureOrNull?.userMessage ?? 'Could not clear the notebook.'
          : 'Deleted $removed note${removed == 1 ? '' : 's'}.';
    });
  }

  Future<void> _loadDemo(bool replaceExisting) async {
    final result = await ref
        .read(demoNotebookProvider)
        .load(replaceExisting: replaceExisting);
    ref.invalidate(pendingIndexCountProvider);

    final summary = result.valueOrNull;
    if (summary == null) {
      setState(() {
        _isError = true;
        _message =
            result.failureOrNull?.userMessage ?? 'Could not load samples.';
      });
      return;
    }
    setState(() {
      _isError = false;
      _message =
          'Loaded ${ref.read(demoNotebookProvider).noteCount} sample notes and '
          'indexed ${summary.embedded} passage'
          '${summary.embedded == 1 ? '' : 's'}. Open the Ask tab.';
    });
  }
}

class StorageInfo extends ConsumerWidget {
  const StorageInfo({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final mode = ref.watch(storageModeProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Where your notes live', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Text(
          mode == null
              ? 'On this device. Nothing is uploaded, and the app works with '
                    'no network.'
              : 'On this device, via the browser storage mode "$mode". '
                    'Nothing is uploaded.',
          style: theme.textTheme.bodySmall,
        ),
        if (mode == 'inMemory') ...[
          const SizedBox(height: 8),
          Text(
            'This browser gave no persistent storage, so notes will be lost '
            'when the tab closes.',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }
}
