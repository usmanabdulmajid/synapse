library;

import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_router.gr.dart';
import '../../app/destinations.dart';
import '../../design/design.dart';
import '../../l10n/l10n.dart';
import '../notes/note_selection.dart';

@RoutePage()
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const int _notesIndex = 0;

  static const _icons = [
    LucideIcons.file_text,
    LucideIcons.messages_square,
    LucideIcons.settings,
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
        final l10n = context.l10n;

        final titles = [l10n.titleNotes, l10n.titleAsk, l10n.titleSettings];
        final labels = [l10n.navNotes, l10n.navAsk, l10n.navSettings];
        final destinations = [
          for (var i = 0; i < _icons.length; i++)
            GlassNavItem(icon: _icons[i], label: labels[i]),
        ];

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
                      l10n.notesSelected(selection.count),
                      key: const ValueKey('note-selection-count'),
                    )
                  : Text(titles[index], key: ValueKey('title-$index')),
            ),

            actions: selecting
                ? [
                    TextButton(
                      onPressed: selection.busy
                          ? null
                          : () => ref
                                .read(noteSelectionProvider.notifier)
                                .clear(),
                      child: Text(l10n.shellCancel),
                    ),
                    IconButton(
                      tooltip: l10n.shellDeleteSelectedNotes,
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
            items: destinations,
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
