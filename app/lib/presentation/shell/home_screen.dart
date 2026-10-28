library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/destinations.dart';
import '../../design/design.dart';
import '../notes/note_selection.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  static const _titles = ['Synapse', 'Ask', 'Settings'];

  static const int _notesIndex = 0;

  static const _destinations = [
    GlassNavItem(icon: LucideIcons.file_text, label: 'Notes'),
    GlassNavItem(icon: LucideIcons.messages_square, label: 'Ask'),
    GlassNavItem(icon: LucideIcons.settings, label: 'Settings'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = navigationShell.currentIndex;
    final selection = ref.watch(noteSelectionProvider);
    final selecting = index == _notesIndex && selection.isActive;

    return Scaffold(
      appBar: AppBar(
        title: AnimatedSwitcher(
          duration: SynapseMotion.selection,
          child: selecting
              ? Text(
                  '${selection.count} selected',
                  key: const ValueKey('note-selection-count'),
                )
              : Text(_titles[index], key: ValueKey('title-$index')),
        ),

        actions: selecting
            ? [
                TextButton(
                  onPressed: selection.busy
                      ? null
                      : () => ref.read(noteSelectionProvider.notifier).clear(),
                  child: const Text('Cancel'),
                ),
                IconButton(
                  tooltip: 'Delete selected notes',
                  icon: const Icon(LucideIcons.trash),
                  onPressed: selection.busy
                      ? null
                      : () => unawaited(deleteSelectedNotes(context, ref)),
                ),
              ]
            : null,
      ),

      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: GlassNavBar(
        items: _destinations,
        selectedIndex: index,
        onSelect: (next) {
          if (next != _notesIndex) {
            ref.read(noteSelectionProvider.notifier).clear();
          }
          navigationShell.goBranch(next);
        },

        onAddNote: () {
          ref.read(noteSelectionProvider.notifier).clear();
          context.push(const NewNoteDestination().location);
        },
      ),
    );
  }
}
