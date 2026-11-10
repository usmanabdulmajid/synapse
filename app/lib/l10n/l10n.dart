library;

import 'package:flutter/widgets.dart';

import '../app/destinations.dart';
import 'app_localizations.dart';

export 'app_localizations.dart';

AppLocalizations l10nOf(BuildContext context) =>
    Localizations.of<AppLocalizations>(context, AppLocalizations) ??
    lookupAppLocalizations(resolvedAppLocale(null));

Locale resolvedAppLocale(Locale? preference, {List<Locale>? platformLocales}) {
  final preferred = [?preference, ...platformLocales ?? _platformLocales()];
  return basicLocaleListResolution(
    preferred,
    AppLocalizations.supportedLocales,
  );
}

List<Locale> _platformLocales() {
  final binding = WidgetsBinding.instance;
  return binding.platformDispatcher.locales;
}

String destinationTitle(AppLocalizations l10n, Destination destination) =>
    switch (destination) {
      NotesListDestination() => l10n.titleNotes,
      NoteDestination() => l10n.titleNote,
      RelatedNotesDestination() => l10n.titleRelatedNotes,
      NewNoteDestination() => l10n.titleNewNote,
      AskDestination() => l10n.titleAsk,
      OtherRetrievedNotesDestination() => l10n.titleOtherRetrievedNotes,
      SettingsDestination() => l10n.titleSettings,
      AnswerGenerationDestination() => l10n.titleAnswerGeneration,
      SearchIndexingDestination() => l10n.titleSearchIndexing,
      NotebookDataDestination() => l10n.titleNotebookData,
      PrivacyStorageDestination() => l10n.titlePrivacyStorage,
      HowItWorksDestination() => l10n.titleHowItWorks,
      AdvancedDemoDestination() => l10n.titleAdvancedDemo,
      LanguageDestination() => l10n.titleLanguage,
    };

extension SynapseLocalizations on BuildContext {
  AppLocalizations get l10n => l10nOf(this);
}
