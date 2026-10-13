library;

import 'package:flutter_web_plugins/url_strategy.dart';

import 'destinations.dart';

const String appName = 'Synapse';

const String pageTitleSuffix = ' · $appName';

String pageTitleFor(Destination destination) =>
    '${destination.displayTitle}$pageTitleSuffix';

void useShareableUrls() => usePathUrlStrategy();

String initialLocationFor(Uri base, {String basePath = ''}) {
  final path = base.path;
  if (path.isEmpty || path == '/') return defaultLocation;

  if (basePath.isNotEmpty) {
    if (path == basePath) return defaultLocation;
    if (path.startsWith('$basePath/')) {
      return '${path.substring(basePath.length)}${_queryOf(base)}';
    }
    return defaultLocation;
  }

  return '$path${_queryOf(base)}';
}

String _queryOf(Uri uri) => uri.hasQuery ? '?${uri.query}' : '';
