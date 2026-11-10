library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:auto_route/auto_route.dart';

import '../../app/destinations.dart';
import '../../design/design.dart';
import '../../l10n/l10n.dart';
import 'locale_providers.dart';
import 'settings_page.dart';
import 'settings_rows.dart';

typedef _Choice = ({Locale? locale, String endonym});

const List<_Choice> _choices = [
  (locale: null, endonym: 'System default'),
  (locale: Locale('en'), endonym: 'English'),
  (locale: Locale('fr'), endonym: 'Français'),
  (locale: Locale('es'), endonym: 'Español'),
  (locale: Locale('pt'), endonym: 'Português'),
  (locale: Locale('de'), endonym: 'Deutsch'),
  (locale: Locale('ar'), endonym: 'العربية'),
  (locale: Locale('sw'), endonym: 'Kiswahili'),
  (locale: Locale('zh'), endonym: '中文'),
  (locale: Locale('ja'), endonym: '日本語'),
];

String _endonymOf(Locale? locale) {
  if (locale == null) {
    return _choices.first.endonym;
  }
  for (final choice in _choices) {
    if (choice.locale?.languageCode == locale.languageCode) {
      return choice.endonym;
    }
  }
  return locale.languageCode;
}

@RoutePage()
class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final selected = ref.watch(appLocaleProvider).value;

    return SettingsPage(
      title: destinationTitle(l10n, const LanguageDestination()),
      children: [
        SettingsGroup(
          children: [
            for (final choice in _choices)
              SettingsRow(
                icon: choice.locale == null
                    ? LucideIcons.smartphone
                    : LucideIcons.languages,
                title: choice.locale == null
                    ? l10n.languageSystemDefault
                    : choice.endonym,

                subtitle: choice.locale == null
                    ? l10n.languageSystemSubtitle(
                        _endonymOf(Localizations.localeOf(context)),
                      )
                    : null,
                trailing: selected == choice.locale
                    ? Icon(
                        LucideIcons.check,
                        size: SynapseSizing.glyphSm,
                        color: context.synapseColors.primary,
                      )
                    : null,
                onTap: () =>
                    ref.read(appLocaleProvider.notifier).select(choice.locale),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: SynapseSpacing.md),
          child: Text(
            l10n.languageExplanation(AppLocalizations.supportedLocales.length),
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: context.synapseColors.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}
