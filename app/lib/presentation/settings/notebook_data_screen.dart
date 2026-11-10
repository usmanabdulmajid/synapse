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
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.settingsDeleteEveryNote),
        content: Text(context.l10n.settingsRemovesAllNotesFromDeviceIncluding),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.settingsCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.settingsDeleteAll),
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
          ? result.failureOrNull == null
                ? l10n.errorClearNotes
                : failureMessage(l10n, result.failureOrNull!)
          : l10n.settingsDeletedNotes(removed);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SettingsPage(
      title: destinationTitle(context.l10n, const NotebookDataDestination()),
      children: [
        Text(
          context.l10n.settingsNotebookCanLeaveAsOneFile,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: SynapseSpacing.xxl),
        const BackupRestoreSection(),
        const SizedBox(height: SynapseSpacing.xxl),
        SettingsSection(
          title: context.l10n.settingsManageNotes,
          children: [
            SettingsRow(
              icon: LucideIcons.trash,
              title: context.l10n.settingsClearAllNotes,
              subtitle: context.l10n.settingsDeleteEveryNoteDeviceCannotBe,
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
