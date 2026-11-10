library;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_router.gr.dart';
import '../../app/destinations.dart';
import '../../design/design.dart';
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

    final llm = ref.watch(activeLlmProvider);
    final needsKey = llm.value?.providerId == 'extractive-demo';

    return SettingsPage(
      title: const HowItWorksDestination().displayTitle,
      children: [
        Text(
          'A notebook that stays on this device, and can answer questions about '
          'what you wrote.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: SynapseSpacing.xxl),
        SettingsInfoSection(
          title: 'Writing',
          children: [
            Text(
              'A note is a page. Write freely; it saves as you go, on this '
              'device.',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
        const SizedBox(height: SynapseSpacing.xxl),
        SettingsInfoSection(
          title: 'Finding',
          children: [
            Text(
              'Search matches the words you type and the sense of what you '
              'wrote, at the same time. Each result says which one found it.',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
        const SizedBox(height: SynapseSpacing.xxl),
        SettingsInfoSection(
          title: 'Asking',
          children: [
            Text(
              'Ask answers from your own notes and shows the passages it used. '
              'If your notes do not cover the question, it says so instead of '
              'guessing.',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
        const SizedBox(height: SynapseSpacing.xxl),
        SettingsInfoSection(
          title: 'Two ways to answer',
          children: [
            Text(
              'Without an API key, an answer is extracted from your notes — text '
              'chosen from what you wrote. With a key, a model writes the answer, '
              'with the same sources shown. The key is optional.',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
        const SizedBox(height: SynapseSpacing.xxl),
        SettingsInfoSection(
          title: 'Your data',
          children: [
            Text(
              'There is no account and nothing is uploaded. The only thing that '
              'leaves the device is a question you ask, sent to the provider you '
              'chose, and only when a key is set.',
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
              child: const Text('Where your notes and key are kept'),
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
              label: const Text('Add an API key'),
            ),
          ),
        ],
      ],
    );
  }
}
