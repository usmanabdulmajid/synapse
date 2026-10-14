library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:synapse_core/synapse_core.dart';

import '../../core/result.dart';
import '../../design/design.dart';
import '../../domain/notebook_transfer.dart';
import '../../injection.dart';
import '../notebook/indexing_providers.dart';
import '../notebook/notes_providers.dart';
import 'portable_providers.dart';

class PortableControls extends ConsumerStatefulWidget {
  const PortableControls({super.key});

  @override
  ConsumerState<PortableControls> createState() => _PortableControlsState();
}

class _PortableControlsState extends ConsumerState<PortableControls> {
  bool _busy = false;

  bool _readingLastExport = false;

  bool _isError = false;
  String? _message;
  String? _fileName;
  NotebookImportPlan? _plan;
  final Map<String, ConflictChoice> _decisions = {};

  Future<void> _export() async {
    setState(() {
      _busy = true;
      _message = null;
      _isError = false;
    });
    final result = await ref.read(notebookTransferProvider).export();
    if (!mounted) return;

    final outcome = result.valueOrNull;
    if (outcome == null) {
      setState(() {
        _busy = false;
        _isError = true;
        _message = result.failureOrNull?.userMessage ?? 'The export failed.';
      });
      return;
    }
    setState(() {
      _busy = false;
      _isError = false;
      _message = _exportMessage(outcome);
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
    setState(() {
      _busy = true;
      _readingLastExport = useLastExport;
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
        _busy = false;
        _isError = true;
        _message =
            result.failureOrNull?.userMessage ?? 'That file could not be read.';
      });
      return;
    }
    setState(() {
      _busy = false;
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
    final plan = _plan;
    if (plan == null) return;

    setState(() {
      _busy = true;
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
        _busy = false;
        _isError = true;
        _message = result.failureOrNull?.userMessage ?? 'The import failed.';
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
      _busy = false;
      _isError = false;
      _plan = null;
      _fileName = null;
      _decisions.clear();
      _message = _importMessage(outcome);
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final plan = _plan;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Export and import', style: theme.textTheme.titleSmall),
        const SizedBox(height: SynapseSpacing.sm),
        Text(
          'Your notebook leaves as one plain-text file: every note\'s own '
          'markdown, with a manifest holding its tags, its notebook and its '
          'timestamps. Images are named in that manifest with their size but '
          'are not included, so the file stays readable and stays small.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: SynapseSpacing.sm),
        const _ExportInventory(),
        const SizedBox(height: SynapseSpacing.md),
        Wrap(
          spacing: SynapseSpacing.sm,
          runSpacing: SynapseSpacing.sm,
          children: [
            OutlinedButton.icon(
              onPressed: _busy ? null : _export,
              icon: const Icon(LucideIcons.download),
              label: const Text('Export notebook'),
            ),
            if (_busy)
              const Padding(
                padding: EdgeInsets.only(top: SynapseSpacing.sm),
                child: SizedBox(
                  width: SynapseSizing.glyphSm,
                  height: SynapseSizing.glyphSm,
                  child: CircularProgressIndicator(),
                ),
              ),
          ],
        ),
        const SizedBox(height: SynapseSpacing.sm),

        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OutlinedButton.icon(
              onPressed: _busy ? null : _chooseFile,
              icon: const Icon(LucideIcons.file_up),
              label: const Text('Choose a file to import'),
            ),
            const SizedBox(height: SynapseSpacing.xs),
            Text(
              'This opens this device\'s own file chooser, so the file can come '
              'from anywhere you keep it.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: SynapseSpacing.xs),
        TextButton.icon(
          onPressed: _busy ? null : _chooseLastExport,

          icon: const Icon(LucideIcons.file_clock),
          label: const Text('Import the last export instead'),
        ),
        if (_busy) ...[
          const SizedBox(height: SynapseSpacing.sm),
          Text(
            _readingLastExport
                ? 'Reading the last export Synapse saved…'
                : 'Asking this device for a file…',
            style: theme.textTheme.bodySmall,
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
          message: '${_fileName ?? 'This file'}: ${_planSummary(plan)}',
        ),
        if (conflicts.isNotEmpty) ...[
          const SizedBox(height: SynapseSpacing.md),
          Text(
            'Notes that already exist and differ',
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
                'Replace "${_displayTitle(planned.note)}" with the imported '
                'version',
              ),
              subtitle: const Text('Your version and the imported one differ.'),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
        ],
        if (plan.missing.isNotEmpty) ...[
          const SizedBox(height: SynapseSpacing.sm),
          InlineNotice(message: _missingSummary(plan.missing)),
        ],
        if (plan.imagesNotIncluded > 0) ...[
          const SizedBox(height: SynapseSpacing.sm),
          InlineNotice(
            message:
                'This file names ${_count(plan.imagesNotIncluded, 'image')} and '
                'does not include ${plan.imagesNotIncluded == 1 ? 'it' : 'them'}.',
          ),
        ],
        if (plan.unchanged > 0) ...[
          const SizedBox(height: SynapseSpacing.sm),
          InlineNotice(
            message:
                '${_count(plan.unchanged, 'note')} '
                '${plan.unchanged == 1 ? 'is' : 'are'} already the same and '
                '${plan.unchanged == 1 ? 'is' : 'are'} left alone.',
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
              label: Text('Import ${_count(written, 'note')}'),
            ),
            TextButton(
              onPressed: _busy ? null : _cancel,
              child: const Text('Cancel'),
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

    if (inventory.hasError) {
      return InlineNotice(
        tone: NoticeTone.error,
        message: 'Could not read your notebook: ${inventory.error}',
      );
    }

    final value = inventory.value;
    if (value == null) {
      return const InlineNotice(message: 'Reading your notebook…');
    }

    return InlineNotice(
      message:
          'This would export ${_count(value.notes, 'note')}'
          '${value.notebooks == 0 ? '.' : ' in ${_count(value.notebooks, 'notebook')}.'}',
    );
  }
}

String _planSummary(NotebookImportPlan plan) {
  final parts = <String>[
    if (plan.added > 0) '${_count(plan.added, 'new note')} would be added.',
    if (plan.unchanged > 0)
      '${_count(plan.unchanged, 'note')} '
          '${plan.unchanged == 1 ? 'is' : 'are'} already the same.',
    if (plan.conflicts > 0)
      '${_count(plan.conflicts, 'note')} '
          '${plan.conflicts == 1 ? 'exists' : 'exist'} and '
          '${plan.conflicts == 1 ? 'differs' : 'differ'} — choose below.',
  ];
  if (parts.isEmpty) return 'This file holds no notes.';
  return parts.join(' ');
}

String _missingSummary(List<MissingExportField> missing) {
  final fields = <String>{for (final field in missing) field.field}.toList()
    ..sort();
  return 'This file does not carry: ${fields.join(', ')}.';
}

String? _exportMessage(ExportOutcome outcome) => switch (outcome) {
  ExportCancelled() => null,
  ExportWritten(:final fileName, :final notes, :final imagesNotIncluded) =>
    'Exported ${_count(notes, 'note')} as $fileName.'
        '${imagesNotIncluded == 0 ? '' : ' ${_count(imagesNotIncluded, 'image')} '
                  '${imagesNotIncluded == 1 ? 'is' : 'are'} named in it but not included.'}',
};

String _importMessage(ImportOutcome outcome) {
  final parts = <String>[
    if (outcome.added > 0) 'Imported ${_count(outcome.added, 'note')}.',
    if (outcome.replaced > 0) 'Replaced ${_count(outcome.replaced, 'note')}.',
    if (outcome.added == 0 && outcome.replaced == 0) 'Nothing was written.',
    if (outcome.conflictsKept > 0)
      '${_count(outcome.conflictsKept, 'conflicting note')} '
          '${outcome.conflictsKept == 1 ? 'was' : 'were'} left as it is.',
    if (outcome.imagesNotIncluded > 0)
      '${_count(outcome.imagesNotIncluded, 'image')} in this file '
          '${outcome.imagesNotIncluded == 1 ? 'was' : 'were'} not included.',
    if (outcome.missing.isNotEmpty) _missingSummary(outcome.missing),
  ];
  return parts.join(' ');
}

String _displayTitle(PortableNote note) {
  if (note.title.trim().isNotEmpty) return note.title.trim();
  final firstLine = note.body
      .split('\n')
      .map((line) => line.trim())
      .firstWhere((line) => line.isNotEmpty, orElse: () => '');
  if (firstLine.isEmpty) return 'Untitled note';
  return firstLine.length <= 60 ? firstLine : '${firstLine.substring(0, 60)}…';
}

String _count(int n, String noun) => '$n $noun${n == 1 ? '' : 's'}';
