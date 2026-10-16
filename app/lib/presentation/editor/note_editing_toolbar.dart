library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import '../../design/design.dart';

const Key noteEditingToolbar = Key('note-editing-toolbar');

class NoteEditingToolbar extends StatelessWidget {
  const NoteEditingToolbar({
    required this.onChecklist,
    required this.onBulletedList,
    required this.onImage,
    required this.onTags,
    required this.onMore,
    super.key,
  });

  final VoidCallback onChecklist;

  final VoidCallback onBulletedList;

  final VoidCallback onImage;

  final VoidCallback onTags;

  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final colors = context.synapseColors;
    return Semantics(
      container: true,
      label: _toolbarLabel,

      child: SizedBox(
        key: noteEditingToolbar,
        height: SynapseSizing.toolbarHeight,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.canvas,
            border: Border(top: BorderSide(color: colors.outlineHairline)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _ToolbarKey(
                icon: LucideIcons.list_checks,
                name: _checklistLabel,
                onPressed: onChecklist,
              ),
              _ToolbarKey(
                icon: LucideIcons.list,
                name: _bulletedListLabel,
                onPressed: onBulletedList,
              ),
              _ToolbarKey(
                icon: LucideIcons.image,
                name: _imageLabel,
                onPressed: onImage,
              ),
              _ToolbarKey(
                icon: LucideIcons.tag,
                name: _tagsLabel,
                onPressed: onTags,
              ),
              _ToolbarKey(
                icon: LucideIcons.ellipsis,
                name: _moreLabel,
                onPressed: onMore,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolbarKey extends StatelessWidget {
  const _ToolbarKey({
    required this.icon,
    required this.name,
    required this.onPressed,
  });

  final IconData icon;

  final String name;

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: SynapseSizing.toolbarKey,
      height: SynapseSizing.toolbarKey,
      child: IconButton(
        tooltip: name,
        icon: Icon(icon, size: SynapseSizing.glyphMd),
        onPressed: onPressed,
      ),
    );
  }
}

const String _toolbarLabel = 'Editing toolbar';

const String _checklistLabel = 'Checklist';

const String _bulletedListLabel = 'Bulleted list';

const String _imageLabel = 'Image';

const String _tagsLabel = 'Tags';

const String _moreLabel = 'More formatting';
