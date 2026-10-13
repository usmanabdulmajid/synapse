library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../presentation/ask/ask_screen.dart';
import 'destinations.dart';
import 'home_screen.dart';
import 'note_editor_screen.dart';
import 'notes_screen.dart';
import '../presentation/settings/settings_screen.dart';

GoRouter createAppRouter({String initialLocation = defaultLocation}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>();
  final notesNavigatorKey = GlobalKey<NavigatorState>();
  final askNavigatorKey = GlobalKey<NavigatorState>();
  final settingsNavigatorKey = GlobalKey<NavigatorState>();

  const resolver = RouteResolver();

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,

    redirect: (context, state) =>
        resolver.isKnown(state.uri.toString()) ? null : defaultLocation,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            HomeScreen(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            navigatorKey: notesNavigatorKey,
            routes: [
              GoRoute(
                path: defaultLocation,
                builder: (context, state) => const NotesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: askNavigatorKey,
            routes: [
              GoRoute(
                path: '/ask',
                builder: (context, state) => const AskScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: settingsNavigatorKey,
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),

      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/notes/$newNoteSegment',
        builder: (context, state) =>
            const NoteEditorScreen(noteId: newNoteSegment),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/notes/:id',
        builder: (context, state) => NoteEditorScreen(
          noteId: state.pathParameters['id']!,
          highlightStart: _offset(state, 'start'),
          highlightEnd: _offset(state, 'end'),
        ),
      ),
    ],
  );
}

int? _offset(GoRouterState state, String name) =>
    int.tryParse(state.uri.queryParameters[name] ?? '');
