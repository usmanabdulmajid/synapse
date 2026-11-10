library;

import '../../core/result.dart';
import '../../design/design.dart';
import '../../domain/notebook_transfer.dart';
import '../../injection.dart';
import '../../l10n/failure_text.dart';
import '../../l10n/l10n.dart';
import '../notebook/indexing_providers.dart';
import '../notebook/notes_providers.dart';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:synapse_core/synapse_core.dart';

import 'portable_providers.dart';
import 'settings_rows.dart';

class BackupRestoreSection extends ConsumerStatefulWidget {
  const BackupRestoreSection({super.key});

  @override
  ConsumerState<BackupRestoreSection> createState() =>
      _BackupRestoreSectionState();
}

enum _Operation { export, chooseFile, lastExport, apply }

class _BackupRestoreSectionState extends ConsumerState<BackupRestoreSection> {
  _Operation? _operation;

  bool _isError = false;
  String? _message;
  String? _fileName;
  NotebookImportPlan? _plan;
  final Map<String, ConflictChoice> _decisions = {};

  bool get _busy => _operation != null;

  Future<void> _export() async {
    final l10n = context.l10n;
    setState(() {
      _operation = _Operation.export;
      _message = null;
      _isError = false;
    });
    final result = await ref.read(notebookTransferProvider).export();
    if (!mounted) return;

    final outcome = result.valueOrNull;
    if (outcome == null) {
      setState(() {
        _operation = null;
        _isError = true;
        _message = l10n.errorExportFailed;
      });
      return;
    }
    setState(() {
      _operation = null;
      _isError = false;
      _message = _exportMessage(context.l10n, outcome);
    });
  }

  Future<void> _chooseFile() =>
      _read(useLastExport: false, (transfer) => transfer.chooseImport());

  Future<void> _chooseLastExport() =>
      _read(useLastExport: true, (transfer) => transfer.chooseLastExport());

  Future<void> _read(
    Future<Result<ImportChoice>> Function(NotebookTransfer) read, {
    required bool useLastExport,
  }) async {
    final l10n = context.l10n;
    setState(() {
      _operation = useLastExport
          ? _Operation.lastExport
          : _Operation.chooseFile;
      _message = null;
      _isError = false;
      _plan = null;
      _fileName = null;
      _decisions.clear();
    });
    final result = await read(ref.read(notebookTransferProvider));
    if (!mounted) return;

    final choice = result.valueOrNull;
    if (choice == null) {
      setState(() {
        _operation = null;
        _isError = true;
        _message = l10n.errorExportUnreadable;
      });
      return;
    }
    setState(() {
      _operation = null;
      switch (choice) {
        case ImportCancelled():
          _message = null;
        case ImportChosen(:final fileName, :final plan):
          _fileName = fileName;
          _plan = plan;
      }
    });
  }

  Future<void> _apply() async {
    final l10n = context.l10n;
    final plan = _plan;
    if (plan == null) return;

    setState(() {
      _operation = _Operation.apply;
      _message = null;
      _isError = false;
    });
    final result = await ref
        .read(notebookTransferProvider)
        .applyImport(plan, Map<String, ConflictChoice>.of(_decisions));
    if (!mounted) return;

    final outcome = result.valueOrNull;
    if (outcome == null) {
      setState(() {
        _operation = null;
        _isError = true;
        _message = l10n.errorImportFailed;
      });
      return;
    }

    requestReindex(
      indexer: ref.read(backgroundIndexerProvider),
      refreshPendingCount: () => ref.invalidate(pendingIndexCountProvider),
    );

    ref.invalidate(exportInventoryProvider);
    ref.read(libraryRevisionProvider.notifier).bump();
    if (!mounted) return;

    setState(() {
      _operation = null;
      _isError = false;
      _plan = null;
      _fileName = null;
      _decisions.clear();
      _message = _importMessage(context.l10n, outcome);
    });
  }

  void _cancel() {
    setState(() {
      _plan = null;
      _fileName = null;
      _decisions.clear();
      _message = null;
      _isError = false;
    });
  }

  String? get _readSentence => switch (_operation) {
    _Operation.lastExport => context.l10n.settingsReadingLastExportSynapseSaved,
    _Operation.chooseFile => context.l10n.settingsAskingDeviceFile,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;
    final plan = _plan;
    final readSentence = _readSentence;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsSection(
          title: context.l10n.settingsBackupRestore,
          children: [
            SettingsRow(
              icon: LucideIcons.download,
              title: context.l10n.settingsExportNotebook,
              subtitle: context.l10n.settingsOnePlainTextFileEveryNote,
              showChevron: false,
              onTap: _busy ? null : _export,
              trailing: _operation == _Operation.export
                  ? const SettingsSpinner()
                  : null,
            ),
            SettingsRow(
              icon: LucideIcons.file_up,
              title: context.l10n.settingsChooseFileImport,
              subtitle: context.l10n.settingsOpensDevicesOwnFileChooser,
              showChevron: false,
              onTap: _busy ? null : _chooseFile,
              trailing: _operation == _Operation.chooseFile
                  ? const SettingsSpinner()
                  : null,
            ),
            SettingsRow(
              icon: LucideIcons.file_clock,
              title: context.l10n.settingsImportLastExportInstead,
              subtitle: context.l10n.settingsReadFileSynapseSavedMostRecently,
              showChevron: false,
              onTap: _busy ? null : _chooseLastExport,
              trailing: _operation == _Operation.lastExport
                  ? const SettingsSpinner()
                  : null,
            ),
          ],
        ),
        const SizedBox(height: SynapseSpacing.sm),
        const _ExportInventory(),
        if (readSentence != null) ...[
          const SizedBox(height: SynapseSpacing.md),
          Text(
            readSentence,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
        if (_message case final message?) ...[
          const SizedBox(height: SynapseSpacing.md),
          InlineNotice(
            message: message,
            tone: _isError ? NoticeTone.error : NoticeTone.success,
          ),
        ],
        if (plan != null) _planPanel(theme, plan),
      ],
    );
  }

  Widget _planPanel(ThemeData theme, NotebookImportPlan plan) {
    final conflicts = [
      for (final planned in plan.notes)
        if (planned.status == ImportNoteStatus.conflict) planned,
    ];
    final written = plan.resolve(_decisions).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: SynapseSpacing.md),
        InlineNotice(
          message: context.l10n.settingsPlanLine(
            _fileName ?? context.l10n.settingsThisFile,
            _planSummary(context.l10n, plan),
          ),
        ),
        if (conflicts.isNotEmpty) ...[
          const SizedBox(height: SynapseSpacing.md),
          Text(
            context.l10n.settingsNotesAlreadyExistDiffer,
            style: theme.textTheme.titleSmall,
          ),
          for (final planned in conflicts)
            CheckboxListTile(
              value: _decisions[planned.note.id] == ConflictChoice.replaceLocal,
              onChanged: _busy
                  ? null
                  : (checked) => setState(() {
                      _decisions[planned.note.id] = (checked ?? false)
                          ? ConflictChoice.replaceLocal
                          : ConflictChoice.keepLocal;
                    }),
              title: Text(
                context.l10n.settingsReplaceConflict(
                  _displayTitle(context.l10n, planned.note),
                ),
              ),
              subtitle: Text(context.l10n.settingsVersionImportedOneDiffer),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
        ],
        if (plan.missing.isNotEmpty) ...[
          const SizedBox(height: SynapseSpacing.sm),
          InlineNotice(message: _missingSummary(context.l10n, plan.missing)),
        ],
        if (plan.imagesNotIncluded > 0) ...[
          const SizedBox(height: SynapseSpacing.sm),
          InlineNotice(
            message: context.l10n.settingsImagesNamed(plan.imagesNotIncluded),
          ),
        ],
        if (plan.unchanged > 0) ...[
          const SizedBox(height: SynapseSpacing.sm),
          InlineNotice(
            message: context.l10n.settingsUnchangedNotes(plan.unchanged),
          ),
        ],
        const SizedBox(height: SynapseSpacing.md),
        Wrap(
          spacing: SynapseSpacing.sm,
          runSpacing: SynapseSpacing.sm,
          children: [
            FilledButton.icon(
              onPressed: _busy || written == 0 ? null : _apply,
              icon: const Icon(LucideIcons.check),
              label: Text(context.l10n.settingsImportCount(written)),
            ),
            TextButton(
              onPressed: _busy ? null : _cancel,
              child: Text(context.l10n.settingsCancel),
            ),
          ],
        ),
      ],
    );
  }
}

class _ExportInventory extends ConsumerWidget {
  const _ExportInventory();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inventory = ref.watch(exportInventoryProvider);
    final theme = Theme.of(context);
    final colors = context.synapseColors;

    if (inventory.hasError) {
      return InlineNotice(
        tone: NoticeTone.error,
        message: errorMessage(context.l10n, inventory.error),
      );
    }

    final value = inventory.value;
    if (value == null) {
      return Text(
        context.l10n.settingsReadingNotes,
        style: theme.textTheme.bodySmall?.copyWith(
          color: colors.onSurfaceVariant,
        ),
      );
    }

    return Text(
      context.l10n.settingsWouldExport(value.notes),
      style: theme.textTheme.bodySmall?.copyWith(
        color: colors.onSurfaceVariant,
      ),
    );
  }
}

String _planSummary(AppLocalizations l10n, NotebookImportPlan plan) {
  final parts = <String>[
    if (plan.added > 0) l10n.settingsPlanAdded(plan.added),
    if (plan.unchanged > 0) l10n.settingsPlanUnchanged(plan.unchanged),
    if (plan.conflicts > 0) l10n.settingsPlanConflicts(plan.conflicts),
  ];
  if (parts.isEmpty) return l10n.settingsPlanNoNotes;
  return parts.join(' ');
}

String _missingSummary(
  AppLocalizations l10n,
  List<MissingExportField> missing,
) {
  final fields = <String>{for (final field in missing) field.field}.toList()
    ..sort();

  return l10n.settingsMissingFields(fields.join(', '));
}

String? _exportMessage(AppLocalizations l10n, ExportOutcome outcome) =>
    switch (outcome) {
      ExportCancelled() => null,
      ExportWritten(:final fileName, :final notes, :final imagesNotIncluded) =>
        [
          l10n.settingsExportedAs(notes, fileName),
          if (imagesNotIncluded > 0)
            l10n.settingsExportedImagesOmitted(imagesNotIncluded),
        ].join(' '),
    };

String _importMessage(AppLocalizations l10n, ImportOutcome outcome) {
  final parts = <String>[
    if (outcome.added > 0) l10n.settingsImportedNotes(outcome.added),
    if (outcome.replaced > 0) l10n.settingsReplacedNotes(outcome.replaced),
    if (outcome.added == 0 && outcome.replaced == 0)
      l10n.settingsNothingWritten,
    if (outcome.conflictsKept > 0)
      l10n.settingsConflictsKept(outcome.conflictsKept),
    if (outcome.imagesNotIncluded > 0)
      l10n.settingsImagesOmitted(outcome.imagesNotIncluded),
    if (outcome.missing.isNotEmpty) _missingSummary(l10n, outcome.missing),
  ];
  return parts.join(' ');
}

String _displayTitle(AppLocalizations l10n, PortableNote note) {
  if (note.title.trim().isNotEmpty) return note.title.trim();
  final firstLine = note.body
      .split('\n')
      .map((line) => line.trim())
      .firstWhere((line) => line.isNotEmpty, orElse: () => '');
  if (firstLine.isEmpty) return l10n.editorUntitledNote;
  return firstLine.length <= 60 ? firstLine : '${firstLine.substring(0, 60)}…';
}
