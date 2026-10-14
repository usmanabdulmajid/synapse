library;

import 'package:go_router/go_router.dart';

import 'destinations.dart';

bool handleBack(GoRouter router) {
  final decision = const RouteResolver().back(
    router.routerDelegate.currentConfiguration.uri.toString(),
    canPop: router.canPop(),
  );
  switch (decision) {
    case PopBack():
      router.pop();
      return true;
    case GoBack(:final destination):
      router.go(destination.location);
      return true;
    case LeaveApp():
      return false;
  }
}
