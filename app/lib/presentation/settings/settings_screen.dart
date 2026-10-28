library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';

import '../../app/destinations.dart';
import '../../design/design.dart';
import 'appearance_switcher.dart';
import 'settings_rows.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;

    final insets = MediaQuery.paddingOf(context);
    final bottomClearance = insets.bottom + SynapseSpacing.xxl;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        SynapseSpacing.lg + insets.left,
        SynapseSpacing.xl,
        SynapseSpacing.lg + insets.right,
        bottomClearance,
      ),
      children: [
        Text(
          'Configure your notebook.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: SynapseSpacing.xxl),
        const AppearanceSection(),
        const SizedBox(height: SynapseSpacing.xxl),
        SettingsGroup(
          children: [
            SettingsRow(
              icon: LucideIcons.sparkles,
              title: 'Answer generation',
              subtitle: 'Choose how replies are written.',
              onTap: () => _open(context, const AnswerGenerationDestination()),
            ),
            SettingsRow(
              icon: LucideIcons.search,
              title: 'Search & indexing',
              subtitle: 'Keep every note searchable by meaning.',
              onTap: () => _open(context, const SearchIndexingDestination()),
            ),
          ],
        ),
        const SizedBox(height: SynapseSpacing.xl),
        SettingsGroup(
          children: [
            SettingsRow(
              icon: LucideIcons.notebook,
              title: 'Notebook & data',
              subtitle: 'Back up, restore, or clear your notes.',
              onTap: () => _open(context, const NotebookDataDestination()),
            ),
            SettingsRow(
              icon: LucideIcons.shield_check,
              title: 'Privacy & storage',
              subtitle: 'Where your notes and key are kept.',
              onTap: () => _open(context, const PrivacyStorageDestination()),
            ),
          ],
        ),
        const SizedBox(height: SynapseSpacing.xxl),
        SettingsRow(
          icon: LucideIcons.flask_conical,
          title: 'Advanced / Demo',
          subtitle: 'Sample notes and testing tools.',
          tone: SettingsRowTone.quiet,
          onTap: () => _open(context, const AdvancedDemoDestination()),
        ),
      ],
    );
  }

  void _open(BuildContext context, SettingsPageDestination destination) {
    context.push(destination.location);
  }
}
