library;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import '../design/design.dart';
import 'back.dart';
import 'destinations.dart';
import 'app_router.gr.dart';

@AutoRouterConfig()
class AppRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => [
    RedirectRoute(path: '/', redirectTo: defaultLocation),

    AutoRoute(path: '/notes/:id/related', page: RelatedNotesRoute.page),
    AutoRoute(path: '/notes/:id', page: NoteEditorRoute.page),
    AutoRoute(path: '/ask/other', page: OtherRetrievedNotesRoute.page),
    AutoRoute(path: '/settings/answer', page: AnswerGenerationRoute.page),
    AutoRoute(path: '/settings/indexing', page: SearchIndexingRoute.page),
    AutoRoute(path: '/settings/data', page: NotebookDataRoute.page),
    AutoRoute(path: '/settings/privacy', page: PrivacyStorageRoute.page),
    AutoRoute(path: '/settings/how-it-works', page: HowItWorksRoute.page),
    AutoRoute(path: '/settings/language', page: LanguageRoute.page),
    AutoRoute(path: '/settings/advanced', page: AdvancedDemoRoute.page),

    AutoRoute(
      path: '/',
      page: HomeRoute.page,
      children: [
        AutoRoute(path: 'notes', page: NotesRoute.page, initial: true),
        AutoRoute(path: 'ask', page: AskRoute.page),
        AutoRoute(path: 'settings', page: SettingsRoute.page),
      ],
    ),

    RedirectRoute(path: '*', redirectTo: defaultLocation),
  ];
}

SynapseRouter createAppRouter({String? initialLocation}) {
  final router = AppRouter();

  final delegate = router.delegate(
    placeholder: (context) => ColoredBox(
      color: context.synapseColors.canvas,
      child: const SizedBox.expand(),
    ),
  );
  final provider = router.routeInfoProvider(
    initialRouteInformation: initialLocation == null
        ? null
        : RouteInformation(uri: Uri.parse(initialLocation)),
  );

  final backDispatcher = _BackDispatcher(() => handleBack(router));

  final config = RouterConfig<UrlState>(
    routeInformationParser: router.defaultRouteParser(),
    routeInformationProvider: provider,
    backButtonDispatcher: backDispatcher,
    routerDelegate: delegate,
  );

  return SynapseRouter(
    router: router,
    config: config,
    delegate: delegate,
    provider: provider,
  );
}

class SynapseRouter {
  SynapseRouter({
    required this.router,
    required this.config,
    required this.delegate,
    required this.provider,
  });

  final AppRouter router;

  final RouterConfig<UrlState> config;

  final AutoRouterDelegate delegate;

  final AutoRouteInformationProvider provider;

  void dispose() {
    router.dispose();
    provider.dispose();
  }
}

class _BackDispatcher extends RootBackButtonDispatcher {
  _BackDispatcher(this.onBack);

  final bool Function() onBack;

  @override
  Future<bool> invokeCallback(Future<bool> defaultValue) async =>
      onBack() || await super.invokeCallback(defaultValue);
}
