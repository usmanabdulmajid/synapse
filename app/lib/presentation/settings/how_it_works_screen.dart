library;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_router.gr.dart';
import '../../app/destinations.dart';
import '../../design/design.dart';
import '../../l10n/l10n.dart';
import '../../injection.dart';
import 'settings_page.dart';
import 'settings_rows.dart';

@RoutePage()
class HowItWorksScreen extends ConsumerWidget {
  const HowItWorksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;

    final enabled = ref.watch(answerGenerationEnabledProvider).value ?? true;
    final key = ref.watch(apiKeyProvider);
    final needsKey =
        enabled && key.hasValue && (key.value?.trim().isEmpty ?? true);

    return SettingsPage(
      title: destinationTitle(context.l10n, const HowItWorksDestination()),
      children: [
        Text(context.l10n.howItWorksIntro, style: theme.textTheme.bodyMedium),
        const SizedBox(height: SynapseSpacing.xxl),
        SettingsInfoSection(
          title: context.l10n.howItWorksWritingTitle,
          children: [
            Text(
              context.l10n.howItWorksWritingBody,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
        const SizedBox(height: SynapseSpacing.xxl),
        SettingsInfoSection(
          title: context.l10n.howItWorksFindingTitle,
          children: [
            Text(
              context.l10n.howItWorksFindingBody,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
        const SizedBox(height: SynapseSpacing.xxl),
        SettingsInfoSection(
          title: context.l10n.howItWorksAskingTitle,
          children: [
            Text(
              context.l10n.howItWorksAskingBody,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
        const SizedBox(height: SynapseSpacing.xxl),
        SettingsInfoSection(
          title: context.l10n.howItWorksTwoWaysTitle,
          children: [
            Text(
              context.l10n.howItWorksTwoWaysBody,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
        const SizedBox(height: SynapseSpacing.xxl),
        SettingsInfoSection(
          title: context.l10n.howItWorksDataTitle,
          children: [
            Text(
              context.l10n.howItWorksDataBody,
              style: theme.textTheme.bodyMedium,
            ),
            TextButton(
              onPressed: () =>
                  context.router.root.push(const PrivacyStorageRoute()),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: SynapseSpacing.none,
                ),
                foregroundColor: colors.primary,
              ),
              child: Text(context.l10n.howItWorksSeePrivacy),
            ),
          ],
        ),

        if (needsKey) ...[
          const SizedBox(height: SynapseSpacing.md),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () =>
                  context.router.root.push(const AnswerGenerationRoute()),

              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: SynapseSpacing.none,
                ),
                alignment: AlignmentDirectional.centerStart,
              ),
              icon: const Icon(
                LucideIcons.key_round,
                size: SynapseSizing.glyphSm,
              ),
              label: Text(context.l10n.howItWorksAddKey),
            ),
          ),
        ],
      ],
    );
  }
}
