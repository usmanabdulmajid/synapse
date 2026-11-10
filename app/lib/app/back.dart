library;

import 'dart:async';

import 'package:auto_route/auto_route.dart';

import 'destinations.dart';

bool handleBack(StackRouter router) {
  if (_backInFlight[router] ?? false) return true;
  final decision = const RouteResolver().back(
    router.currentPath,
    canPop: router.canPop(),
  );
  switch (decision) {
    case PopBack():
      _backInFlight[router] = true;
      unawaited(
        router.maybePop().whenComplete(() => _backInFlight[router] = false),
      );
      return true;
    case GoBack(:final destination):
      _backInFlight[router] = true;
      unawaited(
        _goBackTo(
          router,
          destination.location,
        ).whenComplete(() => _backInFlight[router] = false),
      );
      return true;
    case LeaveApp():
      return false;
  }
}

final Expando<bool> _backInFlight = Expando<bool>('backInFlight');

Future<void> _goBackTo(StackRouter router, String location) async {
  final shellMounted = router.stackData.any((page) => page.path == '/');
  if (shellMounted) {
    await router.navigatePath(location, includePrefixMatches: true);
    return;
  }

  final routes = router.buildPageRoutesStack(
    location,
    includePrefixMatches: true,
  );
  if (routes == null || routes.isEmpty) return;
  await router.replaceAll(routes);
}
