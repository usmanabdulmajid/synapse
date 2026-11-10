library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import '../../design/design.dart';
import '../../l10n/l10n.dart';

const Key noteColorPickerDialog = Key('note-color-picker');

Key noteColorSwatchKey(SynapsePaperTone tone) =>
    Key('note-color-swatch-${tone.id}');

String noteColorLabel(AppLocalizations l10n, SynapsePaperTone tone) =>
    l10n.editorPaperTone('${tone.id[0].toUpperCase()}${tone.id.substring(1)}');

Future<SynapsePaperTone?> showNoteColorPicker(
  BuildContext context, {
  required SynapsePaperTone selected,
}) {
  return showDialog<SynapsePaperTone>(
    context: context,
    builder: (_) => _NoteColorPickerDialog(selected: selected),
  );
}

class _NoteColorPickerDialog extends StatelessWidget {
  const _NoteColorPickerDialog({required this.selected});

  final SynapsePaperTone selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.synapseColors;
    return Dialog(
      key: noteColorPickerDialog,

      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(SynapseRadius.xxxl)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(SynapseSpacing.xl),

        child: SizedBox(
          width: SynapseSizing.toolbarKey * 4 + SynapseSpacing.md * 3,
          child: Wrap(
            spacing: SynapseSpacing.md,
            runSpacing: SynapseSpacing.md,
            children: [
              for (final tone in SynapsePaperPalette.tones)
                _PaperSwatch(tone: tone, selected: tone == selected),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaperSwatch extends StatelessWidget {
  const _PaperSwatch({required this.tone, required this.selected});

  final SynapsePaperTone tone;

  final bool selected;

  void _choose(BuildContext context) => Navigator.of(context).pop(tone);

  @override
  Widget build(BuildContext context) {
    final colors = context.synapseColors;
    return Semantics(
      key: noteColorSwatchKey(tone),

      button: true,
      selected: selected,
      label: noteColorLabel(context.l10n, tone),
      onTap: () => _choose(context),
      child: SizedBox(
        width: SynapseSizing.toolbarKey,
        height: SynapseSizing.toolbarKey,
        child: GestureDetector(
          excludeFromSemantics: true,
          behavior: HitTestBehavior.opaque,
          onTap: () => _choose(context),
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: tone.paper,

              border: Border.all(
                color: selected ? tone.ink : colors.outlineHairline,
              ),
            ),
            child: selected
                ? Icon(
                    LucideIcons.check,
                    size: SynapseSizing.glyphSm,
                    color: tone.ink,
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
