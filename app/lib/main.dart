import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'design/design.dart';
import 'presentation/app_router.dart';
import 'presentation/destinations.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: SynapseApp()));
}

class SynapseApp extends StatefulWidget {
  const SynapseApp({this.initialLocation = defaultLocation, super.key});

  final String initialLocation;

  @override
  State<SynapseApp> createState() => _SynapseAppState();
}

class _SynapseAppState extends State<SynapseApp> {
  late final GoRouter _router = createAppRouter(
    initialLocation: widget.initialLocation,
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Synapse',
      debugShowCheckedModeBanner: false,
      theme: SynapseTheme.light,
      darkTheme: SynapseTheme.dark,
      routerConfig: _router,
    );
  }
}
