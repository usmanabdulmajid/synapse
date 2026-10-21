library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';

import '../../app/destinations.dart';
import '../../design/design.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({required this.title, required this.children, super.key});

  final String title;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrow_left),
          tooltip: 'Back',
          onPressed: () => _back(context),
        ),
        title: Text(title),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          SynapseSpacing.lg + insets.left,
          SynapseSpacing.lg,
          SynapseSpacing.lg + insets.right,
          insets.bottom + SynapseSpacing.xxl,
        ),
        children: children,
      ),
    );
  }

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(const SettingsDestination().location);
    }
  }
}
