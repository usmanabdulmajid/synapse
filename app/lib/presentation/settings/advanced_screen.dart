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
class AdvancedDemoScreen extends ConsumerStatefulWidget {
  const AdvancedDemoScreen({super.key});

  @override
  ConsumerState<AdvancedDemoScreen> createState() => _AdvancedDemoScreenState();
}

enum _SampleAction { load, replace }

class _AdvancedDemoScreenState extends ConsumerState<AdvancedDemoScreen> {
  _SampleAction? _running;
  String? _message;
  bool _isError = false;

  Future<void> _loadDemo({
    required bool replaceExisting,
    required _SampleAction action,
  }) async {
    final l10n = context.l10n;
    setState(() {
      _running = action;
      _message = null;
      _isError = false;
    });
    final result = await ref
        .read(demoNotesProvider)
        .load(replaceExisting: replaceExisting);
    ref.invalidate(pendingIndexCountProvider);

    ref.read(libraryRevisionProvider.notifier).bump();
    if (!mounted) return;

    final summary = result.valueOrNull;
    if (summary == null) {
      setState(() {
        _running = null;

        _isError = true;
        _message = result.failureOrNull == null
            ? l10n.errorLoadSamples
            : failureMessage(l10n, result.failureOrNull!);
      });
      return;
    }
    setState(() {
      _running = null;
      _isError = false;
      _message = context.l10n.settingsDemoLoaded(
        ref.read(demoNotesProvider).noteCount,
        summary.embedded,
      );
    });
  }

  Future<void> _confirmReplace() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.settingsReplaceNotebook),
        content: Text(context.l10n.settingsDeletesEveryNoteDeviceReplacesThem),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.settingsCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.settingsReplaceNotes),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false) || !mounted) return;
    await _loadDemo(replaceExisting: true, action: _SampleAction.replace);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;

    return SettingsPage(
      title: destinationTitle(context.l10n, const AdvancedDemoDestination()),
      children: [
        Text(
          context.l10n.settingsToolsTestingDemonstrationsTheseActionsChange,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: SynapseSpacing.xxl),
        SettingsSection(
          title: context.l10n.settingsSampleNotes,
          description: context.l10n.settingsReadyMadeNotebookTryingApp,
          children: [
            SettingsRow(
              icon: LucideIcons.flask_conical,
              title: context.l10n.settingsLoadSampleNotes,
              subtitle: context.l10n.settingsDemoAddsSamples,
              showChevron: false,
              onTap: _running == null
                  ? () => _loadDemo(
                      replaceExisting: false,
                      action: _SampleAction.load,
                    )
                  : null,
              trailing: _running == _SampleAction.load
                  ? const SettingsSpinner()
                  : null,
            ),
            SettingsRow(
              icon: LucideIcons.rotate_ccw,
              title: context.l10n.settingsReplaceSampleNotes,
              subtitle:
                  context.l10n.settingsDeletesNotesHereLoadsSamplesInstead,
              tone: SettingsRowTone.destructive,
              showChevron: false,
              onTap: _running == null ? _confirmReplace : null,
              trailing: _running == _SampleAction.replace
                  ? const SettingsSpinner()
                  : null,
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
