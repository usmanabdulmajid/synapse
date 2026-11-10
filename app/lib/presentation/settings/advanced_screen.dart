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
        _message =
            result.failureOrNull?.userMessage ?? 'Could not load samples.';
      });
      return;
    }
    setState(() {
      _running = null;
      _isError = false;
      _message =
          'Loaded ${ref.read(demoNotesProvider).noteCount} sample notes and '
          'indexed ${summary.embedded} passage'
          '${summary.embedded == 1 ? '' : 's'}. Open the Ask tab.';
    });
  }

  Future<void> _confirmReplace() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Replace your notebook?'),
        content: const Text(
          'This deletes every note on this device and replaces them with the '
          'sample notebook. It cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Replace notes'),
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
      title: const AdvancedDemoDestination().displayTitle,
      children: [
        Text(
          'Tools for testing and demonstrations. These actions change the '
          'notebook on this device.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: SynapseSpacing.xxl),
        SettingsSection(
          title: 'Sample notes',
          description: 'A ready-made notebook for trying the app.',
          children: [
            SettingsRow(
              icon: LucideIcons.flask_conical,
              title: 'Load sample notes',
              subtitle: 'Adds the samples to an empty notebook.',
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
              title: 'Replace with sample notes',
              subtitle: 'Deletes the notes here and loads the samples instead.',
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
