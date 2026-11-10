library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:auto_route/auto_route.dart';

import '../../app/app_router.gr.dart';
import '../../l10n/l10n.dart';
import '../../app/destinations.dart';
import '../../design/design.dart';
import 'appearance_switcher.dart';
import 'settings_rows.dart';

@RoutePage()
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
          context.l10n.settingsConfigureNotebook,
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
              title: context.l10n.settingsAnswerGeneration,
              subtitle: context.l10n.settingsChooseHowRepliesAreWritten,
              onTap: () => _open(context, const AnswerGenerationDestination()),
            ),
            SettingsRow(
              icon: LucideIcons.search,
              title: context.l10n.settingsSearchIndexing,
              subtitle: context.l10n.settingsKeepEveryNoteSearchableByMeaning,
              onTap: () => _open(context, const SearchIndexingDestination()),
            ),
          ],
        ),
        const SizedBox(height: SynapseSpacing.xl),
        SettingsGroup(
          children: [
            SettingsRow(
              icon: LucideIcons.notebook,
              title: context.l10n.settingsNotebookData,
              subtitle: context.l10n.settingsBackUpRestoreClearNotes,
              onTap: () => _open(context, const NotebookDataDestination()),
            ),
            SettingsRow(
              icon: LucideIcons.shield_check,
              title: context.l10n.settingsPrivacyStorage,
              subtitle: context.l10n.settingsWhereNotesKeyAreKept,
              onTap: () => _open(context, const PrivacyStorageDestination()),
            ),
            SettingsRow(
              icon: LucideIcons.book_open,
              title: context.l10n.settingsHowItWorks,
              subtitle: context.l10n.settingsHowItWorksSubtitle,
              onTap: () => _open(context, const HowItWorksDestination()),
            ),
          ],
        ),
        const SizedBox(height: SynapseSpacing.xxl),
        SettingsRow(
          icon: LucideIcons.flask_conical,
          title: context.l10n.settingsAdvancedDemo,
          subtitle: context.l10n.settingsSampleNotesTestingTools,
          tone: SettingsRowTone.quiet,
          onTap: () => _open(context, const AdvancedDemoDestination()),
        ),
      ],
    );
  }

  void _open(BuildContext context, SettingsPageDestination destination) {
    context.router.root.push(switch (destination) {
      AnswerGenerationDestination() => const AnswerGenerationRoute(),
      SearchIndexingDestination() => const SearchIndexingRoute(),
      NotebookDataDestination() => const NotebookDataRoute(),
      PrivacyStorageDestination() => const PrivacyStorageRoute(),
      HowItWorksDestination() => const HowItWorksRoute(),
      LanguageDestination() => const LanguageRoute(),
      AdvancedDemoDestination() => const AdvancedDemoRoute(),
    });
  }
}
