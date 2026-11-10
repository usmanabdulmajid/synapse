library;

import '../../core/note_body_projection.dart';
import '../../design/design.dart';
import '../../l10n/l10n.dart';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;

const Key noteEditingToolbar = Key('note-editing-toolbar');

const Key notePaperKey = Key('note-paper');

class NoteEditingToolbar extends StatelessWidget {
  const NoteEditingToolbar({
    required this.controller,
    required this.tone,
    required this.onBold,
    required this.onItalic,
    required this.onCode,
    required this.onHeading,
    required this.onBulletedList,
    required this.onNumberedList,
    required this.onChecklist,
    required this.onImage,
    required this.onTags,
    required this.onPaper,
    super.key,
  });

  final quill.QuillController? controller;

  final SynapsePaperTone tone;

  final VoidCallback onBold;

  final VoidCallback onItalic;

  final VoidCallback onCode;

  final VoidCallback onHeading;

  final VoidCallback onBulletedList;

  final VoidCallback onNumberedList;

  final VoidCallback onChecklist;

  final VoidCallback onImage;

  final VoidCallback onTags;

  final VoidCallback onPaper;

  @override
  Widget build(BuildContext context) {
    final colors = context.synapseColors;
    return ListenableBuilder(
      listenable: controller ?? _neverNotifies,
      builder: (context, _) {
        final state = NoteFormattingState.from(controller);
        return Semantics(
          container: true,
          label: toolbarLabel(context.l10n),

          child: SizedBox(
            key: noteEditingToolbar,
            height: SynapseSizing.toolbarHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: tone.paper,
                border: Border(top: BorderSide(color: colors.outlineHairline)),
              ),

              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,

                    physics: const ClampingScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: constraints.maxWidth,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _ToolbarKey(
                            ink: tone.ink,
                            icon: LucideIcons.bold,
                            name: boldLabel(context.l10n),
                            active: state.bold,
                            onPressed: onBold,
                          ),
                          _ToolbarKey(
                            ink: tone.ink,
                            icon: LucideIcons.italic,
                            name: italicLabel(context.l10n),
                            active: state.italic,
                            onPressed: onItalic,
                          ),
                          _ToolbarKey(
                            ink: tone.ink,
                            icon: LucideIcons.code,
                            name: codeLabel(context.l10n),
                            active: state.code,
                            onPressed: onCode,
                          ),
                          _ToolbarKey(
                            ink: tone.ink,
                            icon: LucideIcons.heading_2,
                            name: headingLabel(context.l10n),
                            active: state.heading,
                            onPressed: onHeading,
                          ),
                          _ToolbarKey(
                            ink: tone.ink,
                            icon: LucideIcons.list,
                            name: bulletedListLabel(context.l10n),
                            active: state.bulletedList,
                            onPressed: onBulletedList,
                          ),
                          _ToolbarKey(
                            ink: tone.ink,
                            icon: LucideIcons.list_ordered,
                            name: numberedListLabel(context.l10n),
                            active: state.numberedList,
                            onPressed: onNumberedList,
                          ),
                          _ToolbarKey(
                            ink: tone.ink,
                            icon: LucideIcons.list_checks,
                            name: checklistLabel(context.l10n),
                            active: state.checklist,
                            onPressed: onChecklist,
                          ),
                          _ToolbarKey(
                            ink: tone.ink,
                            icon: LucideIcons.image,
                            name: imageLabel(context.l10n),
                            onPressed: onImage,
                          ),
                          _ToolbarKey(
                            ink: tone.ink,
                            icon: LucideIcons.tag,
                            name: tagsLabel(context.l10n),
                            onPressed: onTags,
                          ),

                          _ToolbarKey(
                            ink: tone.ink,
                            key: notePaperKey,
                            gradient: _paperKeyGradient,
                            name: paperLabel(context.l10n),
                            onPressed: onPaper,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

@immutable
class NoteFormattingState {
  const NoteFormattingState({
    this.bold = false,
    this.italic = false,
    this.code = false,
    this.heading = false,
    this.bulletedList = false,
    this.numberedList = false,
    this.checklist = false,
  });

  factory NoteFormattingState.from(quill.QuillController? controller) {
    if (controller == null) return const NoteFormattingState();
    final selection = controller.selection;
    if (!selection.isValid || controller.document.length == 0) {
      return const NoteFormattingState();
    }
    final bold = inlineAttributeActive(controller, quill.Attribute.bold);
    final italic = inlineAttributeActive(controller, quill.Attribute.italic);
    final code = inlineAttributeActive(controller, quill.Attribute.inlineCode);

    final line = lineAtSelection(controller);
    if (line == null) {
      return NoteFormattingState(bold: bold, italic: italic, code: code);
    }
    return NoteFormattingState(
      bold: bold,
      italic: italic,
      code: code,
      heading: headingLevelOf(line) == 2,
      bulletedList: _isBulleted(line),
      numberedList: _isNumbered(line),
      checklist: listCheckedOf(line) != null,
    );
  }

  final bool bold;

  final bool italic;

  final bool code;

  final bool heading;

  final bool bulletedList;

  final bool numberedList;

  final bool checklist;
}

quill.Line? lineAtSelection(quill.QuillController controller) {
  final selection = controller.selection;
  if (!selection.isValid || controller.document.length == 0) return null;
  final lines = documentLines(controller.document);
  if (lines.isEmpty) return null;
  final first = selection.start.clamp(0, controller.document.length - 1);
  var line = lines.first;
  for (final candidate in lines) {
    if (candidate.documentOffset <= first) line = candidate;
  }
  return line;
}

bool inlineAttributeActive(
  quill.QuillController controller,
  quill.Attribute<Object?> attribute,
) =>
    controller.getSelectionStyle().attributes[attribute.key]?.value ==
    attribute.value;

int? headingLevelOf(quill.Line line) {
  final value = line.style.toJson()?[quill.Attribute.header.key];
  return value is int ? value : null;
}

bool _isBulleted(quill.Line line) {
  final list = line.style.toJson()?[quill.Attribute.list.key];
  if (list == quill.Attribute.ul.value) return true;
  if (list != null) return false;
  return line.toPlainText().startsWith(BlockMarker.bulleted.prefix);
}

final RegExp _numberedPrefix = RegExp(r'^\d+\. ');

bool _isNumbered(quill.Line line) {
  final list = line.style.toJson()?[quill.Attribute.list.key];
  if (list == quill.Attribute.ol.value) return true;
  if (list != null) return false;
  return _numberedPrefix.hasMatch(line.toPlainText());
}

class _ToolbarKey extends StatelessWidget {
  const _ToolbarKey({
    required this.name,
    required this.onPressed,
    required this.ink,
    this.icon,
    this.gradient,
    this.active = false,
    super.key,
  }) : assert(
         icon != null || gradient != null,
         'a key draws a glyph or a gradient disc',
       );

  final IconData? icon;

  final Gradient? gradient;

  final String name;

  final Color ink;

  final VoidCallback onPressed;

  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = context.synapseColors;
    return SizedBox(
      width: SynapseSizing.toolbarKey,
      height: SynapseSizing.toolbarKey,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (active)
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.primaryContainer,
              ),
            ),

          if (gradient != null)
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: gradient,
              ),
            ),
          IconButton(
            tooltip: name,
            isSelected: active,
            icon: icon == null
                ? const SizedBox.shrink()
                : Icon(icon, size: SynapseSizing.glyphMd, color: ink),
            selectedIcon: icon == null
                ? const SizedBox.shrink()
                : Icon(
                    icon,
                    size: SynapseSizing.glyphMd,
                    color: colors.onPrimaryContainer,
                  ),
            onPressed: onPressed,
          ),
        ],
      ),
    );
  }
}

const List<SynapsePaperTone> paperKeyTones = [
  SynapsePaperTone.yellow,
  SynapsePaperTone.pink,
  SynapsePaperTone.lavender,
  SynapsePaperTone.blue,
];

final SweepGradient _paperKeyGradient = SweepGradient(
  colors: [for (final tone in paperKeyTones) tone.paper],
);

class _NeverNotifies implements Listenable {
  const _NeverNotifies();

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}
}

const Listenable _neverNotifies = _NeverNotifies();

enum BlockMarker {
  bulleted('- '),

  numbered('1. ');

  const BlockMarker(this.prefix);

  final String prefix;

  quill.Attribute<String?> get listAttribute => switch (this) {
    BlockMarker.bulleted => quill.Attribute.ul,
    BlockMarker.numbered => quill.Attribute.ol,
  };
}

String toolbarLabel(AppLocalizations l10n) => l10n.editorEditingToolbar;

String boldLabel(AppLocalizations l10n) => l10n.editorBold;

String italicLabel(AppLocalizations l10n) => l10n.editorItalic;

String codeLabel(AppLocalizations l10n) => l10n.editorCode;

String headingLabel(AppLocalizations l10n) => l10n.editorHeading;

String bulletedListLabel(AppLocalizations l10n) => l10n.editorBulletedList;

String numberedListLabel(AppLocalizations l10n) => l10n.editorNumberedList;

String checklistLabel(AppLocalizations l10n) => l10n.editorChecklist;

String imageLabel(AppLocalizations l10n) => l10n.editorImage;

String tagsLabel(AppLocalizations l10n) => l10n.editorTags;

String paperLabel(AppLocalizations l10n) => l10n.editorPaperColour;
