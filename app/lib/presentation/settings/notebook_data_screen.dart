library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:auto_route/auto_route.dart';

import '../../app/destinations.dart';
import '../../design/design.dart';
import '../../injection.dart';
import '../notebook/notes_providers.dart';
import '../notebook/startup_providers.dart';
import 'backup_restore_section.dart';
import 'settings_page.dart';
import 'settings_rows.dart';

@RoutePage()
class NotebookDataScreen extends ConsumerStatefulWidget {
  const NotebookDataScreen({super.key});

  @override
  ConsumerState<NotebookDataScreen> createState() => _NotebookDataScreenState();
}

class _NotebookDataScreenState extends ConsumerState<NotebookDataScreen> {
  bool _clearing = false;
  String? _message;
  bool _isError = false;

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
    if (!(confirmed ?? false) || !mounted) return;

    setState(() {
      _clearing = true;
      _message = null;
      _isError = false;
    });
    final result = await ref.read(demoNotesProvider).clearAll();
    ref.invalidate(pendingIndexCountProvider);
    ref.invalidate(demoSeedProvider);

    ref.read(libraryRevisionProvider.notifier).bump();
    if (!mounted) return;

    final removed = result.valueOrNull;
    setState(() {
      _clearing = false;
      _isError = result.isErr;
      _message = removed == null
          ? result.failureOrNull?.userMessage ?? 'Could not clear the notes.'
          : 'Deleted $removed note${removed == 1 ? '' : 's'}.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SettingsPage(
      title: const NotebookDataDestination().displayTitle,
      children: [
        Text(
          'Your notebook can leave as one file and come back the same way. '
          'Everything here stays on this device.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: SynapseSpacing.xxl),
        const BackupRestoreSection(),
        const SizedBox(height: SynapseSpacing.xxl),
        SettingsSection(
          title: 'Manage notes',
          children: [
            SettingsRow(
              icon: LucideIcons.trash,
              title: 'Clear all notes',
              subtitle: 'Delete every note on this device. Cannot be undone.',
              tone: SettingsRowTone.destructive,
              showChevron: false,
              onTap: _clearing ? null : _confirmClear,
              trailing: _clearing ? const SettingsSpinner() : null,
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
