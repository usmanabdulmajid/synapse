import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app_router.dart';
import 'app/destinations.dart';
import 'app/url_strategy.dart';
import 'design/design.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  useShareableUrls();
  runApp(
    ProviderScope(
      child: SynapseApp(initialLocation: initialLocationFor(Uri.base)),
    ),
  );
}

class SynapseApp extends StatefulWidget {
  const SynapseApp({this.initialLocation, super.key});

  final String? initialLocation;

  @override
  State<SynapseApp> createState() => _SynapseAppState();
}

class _SynapseAppState extends State<SynapseApp> {
  late final SynapseRouter _router = createAppRouter(
    initialLocation: widget.initialLocation,
  );

  void _retitle() {
    final location = _router.delegate.currentConfiguration.uri.toString();
    final title = pageTitleFor(const RouteResolver().resolve(location));
    if (title == _lastTitle) return;
    _lastTitle = title;

    final scheme =
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark
        ? SynapseTheme.darkScheme
        : SynapseTheme.lightScheme;
    SystemChrome.setApplicationSwitcherDescription(
      ApplicationSwitcherDescription(
        label: title,
        primaryColor: scheme.primary.toARGB32(),
      ),
    );
  }

  String? _lastTitle;

  @override
  void initState() {
    super.initState();
    _router.delegate.addListener(_retitle);

    WidgetsBinding.instance.addPostFrameCallback((_) => _retitle());
  }

  @override
  void dispose() {
    _router.delegate.removeListener(_retitle);
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final opening = widget.initialLocation;
    return MaterialApp.router(
      title: opening == null
          ? appName
          : pageTitleFor(const RouteResolver().resolve(opening)),
      debugShowCheckedModeBanner: false,
      theme: SynapseTheme.light,
      darkTheme: SynapseTheme.dark,
      routerConfig: _router.config,
    );
  }
}
