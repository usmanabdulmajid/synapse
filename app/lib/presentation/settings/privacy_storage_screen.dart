library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:auto_route/auto_route.dart';

import '../../app/destinations.dart';
import '../../design/design.dart';
import '../../injection.dart';
import 'settings_page.dart';
import 'settings_rows.dart';

@RoutePage()
class PrivacyStorageScreen extends ConsumerWidget {
  const PrivacyStorageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;
    final mode = ref.watch(storageModeProvider);

    return SettingsPage(
      title: const PrivacyStorageDestination().displayTitle,
      children: [
        Text(
          'Synapse is local-first. Your notebook is kept on this device, there '
          'is no Synapse account, and nothing is uploaded to us.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: SynapseSpacing.xxl),
        SettingsInfoSection(
          title: 'Where your notes live',
          children: [
            Text(
              mode == null
                  ? 'On this device. Writing, reading and searching your notes '
                        'work without a network, and nothing is uploaded.'
                  : 'On this device, using the browser\'s "$mode" storage. '
                        'Nothing is uploaded.',
              style: theme.textTheme.bodyMedium,
            ),
            if (mode == inMemoryStorageMode)
              const InlineNotice(
                tone: NoticeTone.error,
                message:
                    'This browser gave no persistent storage, so notes will be '
                    'lost when the tab closes.',
              ),
            Text(
              'Answer generation is the one part that can use the network. '
              'Without a key, answers are extracted on this device. With a key '
              'saved, your question and the passages used to answer it are sent '
              'to the model provider you chose.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: SynapseSpacing.xxl),
        SettingsInfoSection(
          title: 'Where your API key lives',
          children: [
            Text(
              'On Android and iOS, the key is kept in the platform\'s secure '
              'storage — the Keystore on Android and the Keychain on iOS.',
              style: theme.textTheme.bodyMedium,
            ),
            Text(
              'On the web there is no secure storage available to a page, so a '
              'key typed into the demo is readable by anything running on that '
              'page. That is why the demo needs no key at all, and why a '
              'restricted key, or none, is the safer choice there.',
              style: theme.textTheme.bodyMedium,
            ),
            Text(
              'The key is sent only to the provider you choose, and saving an '
              'empty key removes it from this device.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
