library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:auto_route/auto_route.dart';

import '../../l10n/l10n.dart';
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
      title: destinationTitle(context.l10n, const PrivacyStorageDestination()),
      children: [
        Text(
          context.l10n.settingsSynapseLocalFirstNotebookKeptDevice,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: SynapseSpacing.xxl),
        SettingsInfoSection(
          title: context.l10n.settingsWhereNotesLive,
          children: [
            Text(
              mode == null
                  ? context.l10n.settingsDeviceWritingReadingSearchingNotes
                  : '${context.l10n.settingsBrowserStorageBody(mode)} '
                        '${context.l10n.settingsNothingUploadedBody}',
              style: theme.textTheme.bodyMedium,
            ),
            if (mode == inMemoryStorageMode)
              InlineNotice(
                tone: NoticeTone.error,
                message: context.l10n.settingsBrowserGaveNoPersistentStorageSo,
              ),
            Text(
              context.l10n.settingsAnswerGenerationOnePartCanUse,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: SynapseSpacing.xxl),
        SettingsInfoSection(
          title: context.l10n.settingsWhereApiKeyLives,
          children: [
            Text(
              context.l10n.settingsAndroidIosKeyKeptPlatforms,
              style: theme.textTheme.bodyMedium,
            ),
            Text(
              context.l10n.settingsWebThereNoSecureStorageAvailable,
              style: theme.textTheme.bodyMedium,
            ),
            Text(
              context.l10n.settingsKeySentOnlyProviderChooseSaving,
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
