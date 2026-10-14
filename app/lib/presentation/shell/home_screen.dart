library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';

import '../../app/destinations.dart';
import '../../design/design.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  static const _titles = ['Synapse', 'Ask', 'Settings'];

  static const _destinations = [
    GlassNavItem(icon: LucideIcons.file_text, label: 'Notes'),
    GlassNavItem(icon: LucideIcons.messages_square, label: 'Ask'),
    GlassNavItem(icon: LucideIcons.settings, label: 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_titles[navigationShell.currentIndex])),

      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: GlassNavBar(
        items: _destinations,
        selectedIndex: navigationShell.currentIndex,
        onSelect: navigationShell.goBranch,
        onAddNote: () => context.go(const NewNoteDestination().location),
      ),
    );
  }
}
