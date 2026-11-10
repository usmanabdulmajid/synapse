library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:auto_route/auto_route.dart';

import '../../l10n/l10n.dart';
import '../../app/back.dart';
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
        centerTitle: false,
        titleSpacing: SynapseSpacing.lg,
        backgroundColor: context.synapseColors.canvas,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrow_left),
          tooltip: context.l10n.settingsBack,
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
    handleBack(context.router.root);
  }
}
