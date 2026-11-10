library;

import 'dart:async';

import 'package:auto_route/auto_route.dart';

import 'destinations.dart';

bool handleBack(StackRouter router) {
  final decision = const RouteResolver().back(
    router.currentPath,
    canPop: router.canPop(),
  );
  switch (decision) {
    case PopBack():
      unawaited(router.maybePop());
      return true;
    case GoBack(:final destination):
      unawaited(_goBackTo(router, destination.location));
      return true;
    case LeaveApp():
      return false;
  }
}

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
