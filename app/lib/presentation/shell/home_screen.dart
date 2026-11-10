library;

import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_router.gr.dart';
import '../../app/destinations.dart';
import '../../design/design.dart';
import '../notes/note_selection.dart';

@RoutePage()
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const _titles = ['Notes', 'Ask', 'Settings'];

  static const int _notesIndex = 0;

  static const _destinations = [
    GlassNavItem(icon: LucideIcons.file_text, label: 'Notes'),
    GlassNavItem(icon: LucideIcons.messages_square, label: 'Ask'),
    GlassNavItem(icon: LucideIcons.settings, label: 'Settings'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AutoTabsRouter(
      routes: const [NotesRoute(), AskRoute(), SettingsRoute()],
      builder: (context, child) {
        final tabsRouter = AutoTabsRouter.of(context);
        final index = tabsRouter.activeIndex;
        final selection = ref.watch(noteSelectionProvider);
        final selecting = index == _notesIndex && selection.isActive;

        return Scaffold(
          appBar: AppBar(
            centerTitle: false,
            titleSpacing: SynapseSpacing.lg,

            backgroundColor: context.synapseColors.canvas,
            scrolledUnderElevation: 0,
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
                          : () => ref
                                .read(noteSelectionProvider.notifier)
                                .clear(),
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
          body: child,
          bottomNavigationBar: GlassNavBar(
            items: _destinations,
            selectedIndex: index,
            onSelect: (next) {
              if (next != _notesIndex) {
                ref.read(noteSelectionProvider.notifier).clear();
              }
              tabsRouter.setActiveIndex(next);
            },

            onAddNote: () {
              ref.read(noteSelectionProvider.notifier).clear();

              context.router.root.push(NoteEditorRoute(noteId: newNoteSegment));
            },
          ),
        );
      },
    );
  }
}
