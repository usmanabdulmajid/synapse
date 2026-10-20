library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../presentation/ask/ask_screen.dart';
import '../presentation/ask/other_retrieved_notes_screen.dart';
import '../presentation/editor/note_editor_screen.dart';
import '../presentation/notebook/related_notes_screen.dart';
import '../presentation/notes/notes_screen.dart';
import '../presentation/settings/settings_screen.dart';
import '../presentation/shell/home_screen.dart';
import 'back.dart';
import 'destinations.dart';

SynapseRouter createAppRouter({String? initialLocation}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>();
  final notesNavigatorKey = GlobalKey<NavigatorState>();
  final askNavigatorKey = GlobalKey<NavigatorState>();
  final settingsNavigatorKey = GlobalKey<NavigatorState>();

  const resolver = RouteResolver();

  late final GoRouter router;

  final backDispatcher = _BackDispatcher(() => handleBack(router));

  router = GoRouter(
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
        path: '/ask/other',
        builder: (context, state) => const OtherRetrievedNotesScreen(),
      ),

      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/notes/$newNoteSegment',
        builder: (context, state) =>
            const NoteEditorScreen(noteId: newNoteSegment),
      ),

      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/notes/:id/related',
        builder: (context, state) =>
            RelatedNotesScreen(noteId: state.pathParameters['id']!),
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

  return SynapseRouter(
    router: router,
    config: _ConfigWithBack(
      router: router,
      backButtonDispatcher: backDispatcher,
    ),
  );
}

class SynapseRouter {
  SynapseRouter({required this.router, required this.config});

  final GoRouter router;

  final RouterConfig<Object> config;

  GoRouterDelegate get delegate => router.routerDelegate;

  void dispose() => router.dispose();
}

class _ConfigWithBack extends RouterConfig<Object> {
  _ConfigWithBack({
    required GoRouter router,
    required BackButtonDispatcher backButtonDispatcher,
  }) : super(
         routeInformationProvider: router.routeInformationProvider,
         routeInformationParser: router.routeInformationParser,
         routerDelegate: router.routerDelegate,
         backButtonDispatcher: backButtonDispatcher,
       );
}

class _BackDispatcher extends RootBackButtonDispatcher {
  _BackDispatcher(this.onBack);

  final bool Function() onBack;

  @override
  Future<bool> invokeCallback(Future<bool> defaultValue) async =>
      onBack() || await super.invokeCallback(defaultValue);
}

int? _offset(GoRouterState state, String name) =>
    int.tryParse(state.uri.queryParameters[name] ?? '');
