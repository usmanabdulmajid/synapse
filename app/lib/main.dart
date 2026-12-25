import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app_router.dart';
import 'app/destinations.dart';
import 'app/url_strategy.dart';
import 'app/web_base_path.dart'
    if (dart.library.js_interop) 'app/web_base_path_web.dart';
import 'design/design.dart';
import 'l10n/l10n.dart';
import 'presentation/settings/appearance_providers.dart';
import 'presentation/settings/locale_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await initializeDateFormatting();

  useShareableUrls();

  final container = ProviderContainer();
  await container.read(themeModeProvider.future);

  await container.read(appLocaleProvider.future);

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: SynapseApp(
        initialLocation: initialLocationFor(Uri.base, basePath: webBasePath()),
      ),
    ),
  );
}

class SynapseApp extends ConsumerStatefulWidget {
  const SynapseApp({this.initialLocation, super.key});

  final String? initialLocation;

  @override
  ConsumerState<SynapseApp> createState() => _SynapseAppState();
}

class _SynapseAppState extends ConsumerState<SynapseApp>
    with WidgetsBindingObserver {
  late final SynapseRouter _router = createAppRouter(
    initialLocation: widget.initialLocation,
  );

  Future<void> _retitle() async {
    final configuration = _router.delegate.currentConfiguration;

    if (configuration == null || !configuration.hasSegments) return;
    final location = configuration.uri.toString();

    final l10n = lookupAppLocalizations(
      resolvedAppLocale(ref.read(appLocaleProvider).value),
    );
    final title = pageTitleFor(
      destinationTitle(l10n, const RouteResolver().resolve(location)),
    );
    if (title == _lastTitle) return;
    _lastTitle = title;

    final scheme =
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark
        ? SynapseTheme.darkScheme
        : SynapseTheme.lightScheme;

    try {
      await SystemChrome.setApplicationSwitcherDescription(
        ApplicationSwitcherDescription(
          label: title,
          primaryColor: scheme.primary.toARGB32(),
        ),
      );
    } on Object catch (error, stack) {
      debugPrint('Could not set the task title to "$title": $error');
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'synapse',
          context: ErrorDescription('setting the task-switcher title'),
        ),
      );
    }
  }

  String? _lastTitle;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _router.delegate.addListener(() => unawaited(_retitle()));

    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_retitle()));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.delegate.removeListener(_retitle);
    _router.dispose();
    super.dispose();
  }

  @override
  void didChangeAccessibilityFeatures() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final opening = widget.initialLocation;
    final themeMode = ref.watch(themeModeProvider).value ?? ThemeMode.system;

    final locale = ref.watch(appLocaleProvider).value;

    final reduceMotion = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .disableAnimations;
    return MaterialApp.router(
      title: opening == null
          ? appName
          : pageTitleFor(
              destinationTitle(
                lookupAppLocalizations(resolvedAppLocale(locale)),
                const RouteResolver().resolve(opening),
              ),
            ),
      debugShowCheckedModeBanner: false,

      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      themeMode: themeMode,
      theme: SynapseTheme.light,
      darkTheme: SynapseTheme.dark,

      themeAnimationDuration: reduceMotion
          ? Duration.zero
          : SynapseMotion.themeChange,
      themeAnimationCurve: Curves.easeInOut,

      builder: (context, child) => SystemUiRegion(
        style: appSystemUiStyle(context),
        child: child ?? const SizedBox.shrink(),
      ),
      routerConfig: _router.config,
    );
  }
}
