// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appName => 'Synapse';

  @override
  String get navNotes => 'Notizen';

  @override
  String get navAsk => 'Fragen';

  @override
  String get navSettings => 'Einstellungen';

  @override
  String get titleNotes => 'Notizen';

  @override
  String get titleNote => 'Notiz';

  @override
  String get titleRelatedNotes => 'Verwandte Notizen';

  @override
  String get titleNewNote => 'Neue Notiz';

  @override
  String get titleAsk => 'Fragen';

  @override
  String get titleOtherRetrievedNotes => 'Weitere gefundene Notizen';

  @override
  String get titleSettings => 'Einstellungen';

  @override
  String get titleAnswerGeneration => 'Antwortgenerierung';

  @override
  String get titleSearchIndexing => 'Suche & Indexierung';

  @override
  String get titleNotebookData => 'Notizbuch & Daten';

  @override
  String get titlePrivacyStorage => 'Datenschutz & Speicher';

  @override
  String get titleAdvancedDemo => 'Erweitert / Demo';

  @override
  String get actionRetry => 'Erneut versuchen';

  @override
  String get actionDelete => 'Löschen';

  @override
  String notesSelected(int count) {
    return '$count ausgewählt';
  }

  @override
  String get askAddApiKey => 'API-Schlüssel hinzufügen';

  @override
  String get askAnswerGenerationInactive =>
      'Die Antwortgenerierung ist nicht aktiv';

  @override
  String get askEnableAnswerGeneration => 'Aktivieren';

  @override
  String get askAskNotebook => 'Fragen Sie Ihr Notizbuch';

  @override
  String get askAskNotesQuestion => 'Stellen Sie Ihren Notizen eine Frage';

  @override
  String get askBack => 'Zurück';

  @override
  String get askNoOtherRetrievedNotes => 'Keine weiteren gefundenen Notizen';

  @override
  String get askTryAgain => 'Erneut versuchen';

  @override
  String get designAnswer => 'Antwort';

  @override
  String get designOpenNote => 'Notiz öffnen';

  @override
  String get designSources => 'Quellen';

  @override
  String get editorAttachedImage => 'Angehängtes Bild';

  @override
  String get editorCloseImage => 'Bild schließen';

  @override
  String get editorCloseNote => 'Notiz schließen';

  @override
  String get editorDeleteNote => 'Notiz löschen';

  @override
  String get editorLoadingImage => 'Bild wird geladen';

  @override
  String get editorMoreNoteActions => 'Weitere Notizaktionen';

  @override
  String get editorNoteBody => 'Notiztext';

  @override
  String get editorNoteNotFound => 'Notiz nicht gefunden';

  @override
  String get editorNoteTitle => 'Notiztitel';

  @override
  String get editorOpenedAtCitedPassage => 'An der zitierten Stelle geöffnet.';

  @override
  String get editorRemoveImage => 'Bild entfernen';

  @override
  String get editorSeeRelatedNotes => 'Verwandte Notizen ansehen';

  @override
  String get editorSomethingWentWrong => 'Etwas ist schiefgelaufen';

  @override
  String get editorTitle => 'Titel';

  @override
  String get editorWriteNote => 'Notiz schreiben…';

  @override
  String get notebookBack => 'Zurück';

  @override
  String get notebookCancel => 'Abbrechen';

  @override
  String get notebookCloseTagPicker => 'Tag-Auswahl schließen';

  @override
  String get notebookDelete => 'Löschen';

  @override
  String get notebookTags => 'Tags';

  @override
  String get notesAllNotes => 'Alle Notizen';

  @override
  String get notesGot => 'Verstanden';

  @override
  String get notesNoMatches => 'Keine Treffer';

  @override
  String get notesNoNotesYet => 'Noch keine Notizen';

  @override
  String get notesSomethingWentWrong => 'Etwas ist schiefgelaufen';

  @override
  String get settingsAdvancedDemo => 'Erweitert / Demo';

  @override
  String get settingsAndroidIosKeyKeptPlatforms =>
      'Unter Android und iOS wird der Schlüssel im sicheren Speicher der Plattform aufbewahrt — im Keystore unter Android und im Keychain unter iOS.';

  @override
  String get settingsAnswerGeneration => 'Antwortgenerierung';

  @override
  String get settingsUseAnswerGeneration => 'Antwortgenerierung verwenden';

  @override
  String get settingsAnswerGenerationOn =>
      'Ein. Ein Modell schreibt die Antworten mit Ihrem gespeicherten Schlüssel.';

  @override
  String get settingsAnswerGenerationOnNoKey =>
      'Ein. Speichern Sie unten einen Schlüssel, damit ein Modell Ihre Antworten schreibt.';

  @override
  String get settingsAnswerGenerationOff =>
      'Aus. Antworten werden aus Ihren Notizen extrahiert, auch wenn ein Schlüssel gespeichert ist.';

  @override
  String get settingsAnswerGenerationOnePartCanUse =>
      'Die Antwortgenerierung kann das Netzwerk nutzen. Ohne Schlüssel werden Antworten auf diesem Gerät extrahiert. Mit gespeichertem Schlüssel und aktiver Antwortgenerierung werden Ihre Frage und die zur Antwort verwendeten Passagen an Groq gesendet. Die Texterkennung in Bildern nutzt Google ML Kit, das Nutzungs- und Leistungsdaten an Google senden kann.';

  @override
  String get settingsApiKey => 'API-Schlüssel';

  @override
  String get settingsBack => 'Zurück';

  @override
  String get settingsBackUpRestoreClearNotes =>
      'Sichern, wiederherstellen oder löschen Sie Ihre Notizen.';

  @override
  String get settingsBackupRestore => 'Sichern & wiederherstellen';

  @override
  String get settingsBrowserGaveNoPersistentStorageSo =>
      'Dieser Browser bietet keinen dauerhaften Speicher, daher gehen die Notizen verloren, wenn der Tab geschlossen wird.';

  @override
  String get settingsCancel => 'Abbrechen';

  @override
  String get settingsCheckingIndex => 'Index wird geprüft…';

  @override
  String get settingsChooseFileImport => 'Datei zum Importieren wählen';

  @override
  String get settingsChooseHowRepliesAreWritten =>
      'Wählen Sie, wie Antworten geschrieben werden.';

  @override
  String get settingsChooseHowSynapseLooks =>
      'Wählen Sie, wie Synapse aussieht';

  @override
  String get settingsClearAllNotes => 'Alle Notizen löschen';

  @override
  String get settingsConfigureNotebook => 'Konfigurieren Sie Ihr Notizbuch.';

  @override
  String get settingsDark => 'Dunkel';

  @override
  String get settingsDeleteAll => 'Alle löschen';

  @override
  String get settingsDeleteEveryNote => 'Alle Notizen löschen?';

  @override
  String get settingsDeleteEveryNoteDeviceCannotBe =>
      'Löscht jede Notiz auf diesem Gerät. Kann nicht rückgängig gemacht werden.';

  @override
  String get settingsDeletesEveryNoteDeviceReplacesThem =>
      'Dies löscht jede Notiz auf diesem Gerät und ersetzt sie durch das Beispiel-Notizbuch. Es kann nicht rückgängig gemacht werden.';

  @override
  String get settingsDeletesNotesHereLoadsSamplesInstead =>
      'Löscht die Notizen hier und lädt stattdessen die Beispiele.';

  @override
  String get settingsEmbedAnythingStillWaiting =>
      'Betten Sie alles ein, was noch aussteht.';

  @override
  String get settingsEveryPassageIndexed => 'Jede Passage ist indexiert';

  @override
  String get settingsExportNotebook => 'Notizbuch exportieren';

  @override
  String get settingsImportLastExportInstead =>
      'Stattdessen den letzten Export importieren';

  @override
  String get settingsIndexNow => 'Jetzt indexieren';

  @override
  String get settingsIndexStatus => 'Indexstatus';

  @override
  String get settingsIndexStatusUnavailable => 'Indexstatus nicht verfügbar';

  @override
  String get settingsIndexing => 'Indexierung';

  @override
  String get settingsKeepEveryNoteSearchableByMeaning =>
      'Halten Sie jede Notiz für die Wortvektor-Suche bereit.';

  @override
  String get settingsKeyKeptDevicesSecureStorage =>
      'Unter Android und iOS wird der Schlüssel im sicheren Speicher dieses Geräts aufbewahrt. Im Web liegt er im Sitzungsspeicher und kann von allem gelesen werden, was auf dieser Seite läuft. Beim Schließen des Tabs wird er entfernt.';

  @override
  String get settingsKeySentOnlyProviderChooseSaving =>
      'Der Schlüssel wird nur an Groq gesendet. Wenn Sie einen leeren Schlüssel speichern, wird er von diesem Gerät entfernt.';

  @override
  String get settingsLight => 'Hell';

  @override
  String get settingsLoadSampleNotes => 'Beispielnotizen laden';

  @override
  String get settingsManageNotes => 'Notizen verwalten';

  @override
  String get settingsNewNotesAreSearchableByKeyword =>
      'Neue Notizen sind sofort nach Stichwort durchsuchbar. Die Indexierung ergänzt eine Wortvektor-Rangfolge, die gemeinsame Wörter vergleicht. Sie versteht keine Bedeutung.';

  @override
  String get settingsNotebookCanLeaveAsOneFile =>
      'Ihr Notizbuch kann als eine Datei hinausgehen und auf demselben Weg zurückkommen. Alles hier bleibt auf diesem Gerät.';

  @override
  String get settingsNotebookData => 'Notizbuch & Daten';

  @override
  String get settingsNotesAlreadyExistDiffer =>
      'Notizen, die bereits existieren und abweichen';

  @override
  String get settingsOnePlainTextFileEveryNote =>
      'Eine Klartextdatei mit allen Notizen. Bilder werden genannt, aber nicht mitgeliefert.';

  @override
  String get settingsOpensDevicesOwnFileChooser =>
      'Öffnet die eigene Dateiauswahl dieses Geräts.';

  @override
  String get settingsPrivacyStorage => 'Datenschutz & Speicher';

  @override
  String get settingsReadFileSynapseSavedMostRecently =>
      'Liest die Datei, die Synapse zuletzt gespeichert hat.';

  @override
  String get settingsReadingNotes => 'Notizen werden gelesen…';

  @override
  String get settingsReadyMadeNotebookTryingApp =>
      'Ein fertiges Notizbuch zum Ausprobieren der App.';

  @override
  String get settingsRemovesAllNotesFromDeviceIncluding =>
      'Dies entfernt alle Notizen von diesem Gerät, einschließlich der Beispielnotizen. Es kann nicht rückgängig gemacht werden.';

  @override
  String get settingsReplaceNotebook => 'Notizbuch ersetzen?';

  @override
  String get settingsReplaceNotes => 'Notizen ersetzen';

  @override
  String get settingsReplaceSampleNotes => 'Durch Beispielnotizen ersetzen';

  @override
  String get settingsSampleNotes => 'Beispielnotizen';

  @override
  String get settingsSampleNotesTestingTools =>
      'Beispielnotizen und Testwerkzeuge.';

  @override
  String get settingsSaveKey => 'Schlüssel speichern';

  @override
  String get settingsSearchIndexing => 'Suche & Indexierung';

  @override
  String get settingsSearchMatchesWordsMeaning =>
      'Die Suche kombiniert Stichwort- und Wortvektor-Ranglisten.';

  @override
  String get settingsStoredDeviceOnlyNeverSentAnywhere =>
      'Nur auf diesem Gerät gespeichert. Wird nur an Groq gesendet, wenn Sie eine Frage stellen.';

  @override
  String get settingsSynapseAnswersFromNotesNoKey =>
      'Synapse antwortet aus Ihren Notizen ganz ohne Schlüssel: Die Antwort wird auf diesem Gerät extrahiert. Ein Schlüssel lässt stattdessen ein Modell die Antwort schreiben — weiterhin allein aus Ihren Notizen und weiterhin mit Quellenangabe.';

  @override
  String get settingsSynapseLocalFirstNotebookKeptDevice =>
      'Synapse arbeitet zuerst lokal. Ihr Notizbuch bleibt auf diesem Gerät. Es gibt kein Synapse-Konto, und Synapse lädt Ihr Notizbuch nicht hoch.';

  @override
  String get settingsSystem => 'System';

  @override
  String get settingsTheyAreAlreadySearchableByKeyword =>
      'Sie sind bereits nach Stichwort durchsuchbar.';

  @override
  String get settingsToolsTestingDemonstrationsTheseActionsChange =>
      'Werkzeuge zum Testen und Vorführen. Diese Aktionen ändern das Notizbuch auf diesem Gerät.';

  @override
  String get settingsVersionImportedOneDiffer =>
      'Ihre Version und die importierte unterscheiden sich.';

  @override
  String get settingsWebThereNoSecureStorageAvailable =>
      'Im Web gibt es für eine Seite keinen sicheren Speicher. Der Schlüssel liegt im Sitzungsspeicher und kann von allem gelesen werden, was auf dieser Seite läuft. Beim Schließen des Tabs wird er entfernt. Verwenden Sie im Web einen eingeschränkten Schlüssel oder keinen.';

  @override
  String get settingsWhereApiKeyLives => 'Wo Ihr API-Schlüssel liegt';

  @override
  String get settingsWhereNotesKeyAreKept =>
      'Wo Ihre Notizen und Ihr Schlüssel aufbewahrt werden.';

  @override
  String get settingsWhereNotesLive => 'Wo Ihre Notizen liegen';

  @override
  String get shellCancel => 'Abbrechen';

  @override
  String get shellDeleteSelectedNotes => 'Ausgewählte Notizen löschen';

  @override
  String get askEmptyBody =>
      'Antworten stützen sich nur auf Ihre Notizen und verlinken die verwendeten Stellen. Wenn Ihre Notizen nicht genug Informationen enthalten, wird Ihnen das gesagt statt geraten.';

  @override
  String get notesSearchLabel => 'Notizen durchsuchen';

  @override
  String get notebookTagPickerLabel => 'Tag suchen oder erstellen';

  @override
  String get notebookTagPickerHint => 'Tag suchen oder erstellen…';

  @override
  String get designUngrounded =>
      'Ihre Notizen beantworten das nicht. Es wurde nichts generiert, da die Antwort nicht daraus stammen würde.';

  @override
  String get designUncited => 'Für diese Antwort wurden keine Notizen zitiert.';

  @override
  String get designGroundedCaption =>
      'Basierend auf Informationen aus Ihren Notizen.';

  @override
  String get editorNoteNotFoundBody =>
      'Diese Notiz ist nicht in Ihrem Notizbuch. Vielleicht wurde sie gelöscht, oder der Link ist veraltet.';

  @override
  String get notebookSaveFailedBody =>
      'Eine Notiz konnte nicht gespeichert werden, daher liegt Ihre letzte Änderung nur in der Notiz selbst. Öffnen Sie sie und versuchen Sie es erneut.';

  @override
  String get notebookNoTagsYet =>
      'Noch keine Tags zu dieser Notiz. Geben Sie oben einen Namen ein, um einen hinzuzufügen.';

  @override
  String get notesSearchEmptyBody =>
      'Geben Sie ein Wort oder eine Phrase ein. Ergebnisse werden nach Relevanz sortiert und öffnen die Notiz, aus der sie stammen.';

  @override
  String get notesEmptyBody =>
      'Schreiben Sie Ihre erste Notiz. Sie bleibt auf diesem Gerät und wird hier indexiert, sodass Sie sie nach Stichworten oder nach Wortvektor-Ähnlichkeit durchsuchen und Fragen dazu stellen können, mit Links zu den Stellen, die eine Antwort verwendet hat.';

  @override
  String get settingsDemoAddsSamples =>
      'Fügt die Beispiele zu einem leeren Notizbuch hinzu.';

  @override
  String get notebookNoRelatedYet =>
      'Noch ist nichts anderes in Ihrem Notizbuch dieser Notiz ähnlich.';

  @override
  String get notebookLookingForRelated => 'Verwandte Notizen werden gesucht…';

  @override
  String get errorGeneric => 'Etwas ist schiefgelaufen.';

  @override
  String get errorStorage =>
      'Ihre Notizen konnten nicht gelesen werden. Starten Sie die App neu.';

  @override
  String get errorNoteNotFound => 'Diese Notiz ist nicht in Ihrem Notizbuch.';

  @override
  String get errorNetwork => 'Sie scheinen offline zu sein.';

  @override
  String get errorInvalidKey =>
      'Dieser API-Schlüssel wurde abgelehnt. Prüfen Sie ihn und versuchen Sie es erneut.';

  @override
  String get errorRateLimited =>
      'Vom Anbieter begrenzt. Versuchen Sie es gleich noch einmal.';

  @override
  String get errorProvider =>
      'Der Modellanbieter hat eine unbrauchbare Antwort zurückgegeben.';

  @override
  String get errorEmbeddingMismatch =>
      'Ihre Notizen werden für einen neuen Embedder neu indexiert.';

  @override
  String get errorDemoConflict =>
      'Die Beispielnotizen konnten nicht hinzugefügt werden.';

  @override
  String get errorImagePickCancelled => 'Es wurde kein Bild ausgewählt.';

  @override
  String get errorUnreadableAttachment =>
      'Dieses Bild konnte nicht gelesen werden.';

  @override
  String get errorAttachmentTooLarge => 'Dieses Bild ist zu groß zum Anhängen.';

  @override
  String get errorPhotoPermission =>
      'Synapse konnte Ihre Fotos nicht öffnen. Erlauben Sie den Zugriff in den Einstellungen und versuchen Sie es erneut.';

  @override
  String get errorTextRecognition =>
      'Aus diesem Bild konnte kein Text gelesen werden.';

  @override
  String get errorNotebookTransfer =>
      'Diese Notizbuchdatei konnte nicht gelesen werden.';

  @override
  String get errorExportFailed => 'Der Export ist fehlgeschlagen.';

  @override
  String get errorImportFailed => 'Der Import ist fehlgeschlagen.';

  @override
  String get errorExportUnreadable =>
      'Diese Datei konnte nicht gelesen werden.';

  @override
  String get errorClearNotes => 'Die Notizen konnten nicht gelöscht werden.';

  @override
  String get errorLoadSamples => 'Die Beispiele konnten nicht geladen werden.';

  @override
  String get errorIndexingFailed => 'Die Indexierung ist fehlgeschlagen.';

  @override
  String get errorTagsUnreadable => 'Ihre Tags konnten nicht gelesen werden.';

  @override
  String notesSampleLoaded(int count) {
    return '$count Beispielnotizen geladen, damit es etwas zu durchsuchen gibt. Es sind gewöhnliche Notizen — bearbeiten oder löschen Sie sie frei, oder entfernen Sie sie in den Einstellungen.';
  }

  @override
  String notesPendingIndex(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Passagen müssen noch indexiert werden. Sie sind jetzt nach Stichwort durchsuchbar.',
      one: '1 Passage muss noch indexiert werden. Sie ist jetzt nach Stichwort durchsuchbar.',
    );
    return '$_temp0';
  }

  @override
  String notesNoMatchesBody(String query) {
    return 'Nichts in Ihren Notizen passt zu “$query”. Versuchen Sie andere Wörter oder eine Phrase, von der Sie wissen, dass Sie sie geschrieben haben.';
  }

  @override
  String notesTagScopeLabel(String name) {
    return '#$name';
  }

  @override
  String editorTagCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tags',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String settingsPendingIndexTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Passagen noch zu indexieren',
      one: '1 Passage noch zu indexieren',
    );
    return '$_temp0';
  }

  @override
  String notebookCreateTag(String name) {
    return '#$name erstellen';
  }

  @override
  String notebookRemoveTag(String name) {
    return '#$name entfernen';
  }

  @override
  String settingsDeletedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Notizen gelöscht.',
      one: '1 Notiz gelöscht.',
    );
    return '$_temp0';
  }

  @override
  String get editorImageUnavailable => 'Bild nicht verfügbar';

  @override
  String get editorImageUnreadable => 'Das Bild konnte nicht gelesen werden.';

  @override
  String get editorImageNotShown =>
      'Bild nicht verfügbar: Dieses Bild konnte nicht angezeigt werden.';

  @override
  String settingsReplyModel(String model, String baseUrl) {
    return 'Mit gespeichertem Schlüssel werden Antworten von $model über $baseUrl geschrieben.';
  }

  @override
  String designCitationLabel(int marker) {
    return 'Quellenangabe $marker';
  }

  @override
  String get settingsThisFile => 'Diese Datei';

  @override
  String settingsPlanLine(String fileName, String summary) {
    return '$fileName: $summary';
  }

  @override
  String settingsReplaceConflict(String title) {
    return '“$title” durch die importierte Version ersetzen';
  }

  @override
  String settingsImagesNamed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Diese Datei nennt $count Bilder und enthält sie nicht.',
      one: 'Diese Datei nennt 1 Bild und enthält es nicht.',
    );
    return '$_temp0';
  }

  @override
  String settingsUnchangedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Notizen sind bereits identisch und bleiben unverändert.',
      one: '1 Notiz ist bereits identisch und bleibt unverändert.',
    );
    return '$_temp0';
  }

  @override
  String settingsImportCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Notizen importieren',
      one: '1 Notiz importieren',
    );
    return '$_temp0';
  }

  @override
  String settingsWouldExport(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Notizen',
      one: '1 Notiz',
    );
    return 'Dies würde $_temp0 exportieren.';
  }

  @override
  String settingsPlanAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count neue Notizen würden hinzugefügt.',
      one: '1 neue Notiz würde hinzugefügt.',
    );
    return '$_temp0';
  }

  @override
  String settingsPlanUnchanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Notizen sind bereits identisch.',
      one: '1 Notiz ist bereits identisch.',
    );
    return '$_temp0';
  }

  @override
  String settingsPlanConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Notizen existieren und weichen ab — wählen Sie unten.',
      one: '1 Notiz existiert und weicht ab — wählen Sie unten.',
    );
    return '$_temp0';
  }

  @override
  String get settingsPlanNoNotes => 'Diese Datei enthält keine Notizen.';

  @override
  String settingsMissingFields(String fields) {
    return 'Dieser Datei fehlt: $fields.';
  }

  @override
  String settingsExportedAs(int count, String fileName) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Notizen als $fileName exportiert.',
      one: '1 Notiz als $fileName exportiert.',
    );
    return '$_temp0';
  }

  @override
  String settingsExportedImagesOmitted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Bilder werden darin genannt, sind aber nicht enthalten.',
      one: '1 Bild wird darin genannt, ist aber nicht enthalten.',
    );
    return '$_temp0';
  }

  @override
  String settingsImportedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Notizen importiert.',
      one: '1 Notiz importiert.',
    );
    return '$_temp0';
  }

  @override
  String settingsReplacedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Notizen ersetzt.',
      one: '1 Notiz ersetzt.',
    );
    return '$_temp0';
  }

  @override
  String get settingsNothingWritten => 'Es wurde nichts geschrieben.';

  @override
  String settingsConflictsKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count konfliktbehaftete Notizen wurden unverändert gelassen.',
      one: '1 konfliktbehaftete Notiz wurde unverändert gelassen.',
    );
    return '$_temp0';
  }

  @override
  String settingsImagesOmitted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Bilder in dieser Datei waren nicht enthalten.',
      one: '1 Bild in dieser Datei war nicht enthalten.',
    );
    return '$_temp0';
  }

  @override
  String get editorUntitledNote => 'Unbenannte Notiz';

  @override
  String get titleLanguage => 'Sprache';

  @override
  String get settingsLanguage => 'Sprache';

  @override
  String get settingsLanguageSubtitle => 'Die Sprache, die Synapse spricht.';

  @override
  String languageSystemSubtitle(String language) {
    return 'Wie auf Ihrem Gerät: $language';
  }

  @override
  String languageExplanation(int count) {
    return 'Synapse ist in $count Sprachen verfügbar. Die Oberfläche und die Formatierung von Zahlen und Daten folgen der Sprache, die Sie wählen.';
  }

  @override
  String get askAskQuestionSeePassagesBehindIts =>
      'Stellen Sie eine Frage, um die Passagen hinter ihrer Antwort zu sehen.';

  @override
  String get askNoteUnavailable => 'Notiz nicht verfügbar';

  @override
  String get askThereNoOtherRetrievedPassagesAnswer =>
      'Für diese Antwort gibt es keine weiteren gefundenen Passagen.';

  @override
  String get designAddNote => 'Notiz hinzufügen';

  @override
  String get designCited => 'Nicht zitiert';

  @override
  String get designCitedNote => 'Zitierte Notiz';

  @override
  String get designDeselectNote => 'Notiz abwählen';

  @override
  String get designNewNote => 'Neue Notiz';

  @override
  String get designRetrievedNote => 'Gefundene Notiz';

  @override
  String get designSelectNote => 'Notiz auswählen';

  @override
  String get editorBulletedList => 'Aufzählung';

  @override
  String get editorEditNote => 'Notiz bearbeiten';

  @override
  String get editorEditingToolbar => 'Bearbeitungsleiste';

  @override
  String get editorNoteCouldSavedTextStillHere =>
      'Ihre Notiz konnte nicht gespeichert werden. Ihr Text ist noch hier — versuchen Sie es erneut.';

  @override
  String get editorNumberedList => 'Nummerierte Liste';

  @override
  String get editorPaperColour => 'Papierfarbe';

  @override
  String get editorReadNote => 'Notiz lesen';

  @override
  String get editorSavedNotebook => 'In Ihrem Notizbuch gespeichert.';

  @override
  String get notebookDeleteNote => 'Diese Notiz löschen?';

  @override
  String get notebookNearlySameNote => 'Fast identisch mit dieser Notiz';

  @override
  String get notesCloseSearch => 'Suche schließen';

  @override
  String get notesDeleteFailed =>
      'Diese Notiz konnte nicht gelöscht werden. Ihre Notiz ist noch da.';

  @override
  String get notesDeselectNote => 'Notiz abwählen';

  @override
  String get notesSelectNote => 'Notiz auswählen';

  @override
  String get settingsAskingDeviceFile =>
      'Dieses Gerät wird um eine Datei gebeten…';

  @override
  String get settingsDeviceWritingReadingSearchingNotes =>
      'Auf diesem Gerät. Schreiben, Lesen und Durchsuchen Ihrer Notizen funktionieren ohne Netzwerk. Ihre Notizen werden nicht hochgeladen.';

  @override
  String get settingsHideKey => 'Schlüssel ausblenden';

  @override
  String get settingsKeyRemovedAnswersWillExtractedFrom =>
      'Schlüssel entfernt. Antworten werden aus Ihren Notizen extrahiert.';

  @override
  String get settingsKeySavedDevice =>
      'Auf diesem Gerät ist ein Schlüssel gespeichert.';

  @override
  String get settingsNoKeySavedAnswersExtractedFrom =>
      'Kein Schlüssel gespeichert. Antworten werden aus Ihren Notizen extrahiert.';

  @override
  String get settingsNothingWaitingIndexed =>
      'Nichts wartete auf die Indexierung.';

  @override
  String get settingsReadingLastExportSynapseSaved =>
      'Der letzte von Synapse gespeicherte Export wird gelesen…';

  @override
  String get settingsShowKey => 'Schlüssel anzeigen';

  @override
  String designUngroundedBody(int count, String markers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Ein Teil dieser Antwort zitiert Passagen $markers, die nie in den durchsuchten Notizen waren. Behandeln Sie diese Aussagen als unbelegt.',
      one:
          'Ein Teil dieser Antwort zitiert eine Passage $markers, die nie in den durchsuchten Notizen war. Behandeln Sie diese Aussagen als unbelegt.',
    );
    return '$_temp0';
  }

  @override
  String designViewOtherNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weitere gefundene Notizen ansehen',
      one: '1 weitere gefundene Notiz ansehen',
    );
    return '$_temp0';
  }

  @override
  String get askAnswerIncompleteBody =>
      'Die Antwort ist unvollständig, daher gibt es keine gefundenen Passagen zu zeigen.';

  @override
  String get askAllPassagesInSourcesBody =>
      'Alle gefundenen Passagen, die für diese Antwort verwendet wurden, stehen bereits unter Quellen.';

  @override
  String settingsBrowserStorageBody(String mode) {
    return 'Auf diesem Gerät, mit dem “$mode”-Speicher des Browsers.';
  }

  @override
  String get settingsNothingUploadedBody =>
      'Ihre Notizen werden nicht hochgeladen.';

  @override
  String get editorBold => 'Fett';

  @override
  String get editorHeading => 'Überschrift';

  @override
  String get editorChecklist => 'Checkliste';

  @override
  String get designUncitedBody =>
      'Diese Antwort zitiert keine Passage und lässt sich daher nicht auf eine Notiz zurückführen.';

  @override
  String get settingsAppearance => 'Darstellung';

  @override
  String get titleHowItWorks => 'So funktioniert Synapse';

  @override
  String get settingsHowItWorks => 'So funktioniert Synapse';

  @override
  String get settingsHowItWorksSubtitle =>
      'Schreiben, Finden und Fragen auf einer Seite.';

  @override
  String get languageSystemDefault => 'Systemstandard';

  @override
  String get askAnswering => 'Antwort wird erstellt';

  @override
  String get askSubmit => 'Fragen';

  @override
  String get askGeneratedWithKey => 'Mit Ihrem API-Schlüssel erstellt';

  @override
  String get askExtractedFromNotes => 'Aus Ihren Notizen extrahiert';

  @override
  String get notesLibraryTitle => 'Ihre Bibliothek';

  @override
  String notesLibraryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Notizen',
      one: '1 Notiz',
    );
    return '$_temp0';
  }

  @override
  String get notesSearchAction => 'Suchen';

  @override
  String get matchByKeywords => 'Durch Schlüsselwörter gefunden';

  @override
  String get matchByMeaning => 'Durch Wortvektoren gefunden';

  @override
  String get matchByBoth => 'Durch beides gefunden';

  @override
  String get matchFallback => 'Gefunden';

  @override
  String get howItWorksIntro =>
      'Ein Notizbuch, das auf diesem Gerät bleibt und Fragen zu dem beantworten kann, was Sie geschrieben haben.';

  @override
  String get howItWorksWritingTitle => 'Schreiben';

  @override
  String get howItWorksWritingBody =>
      'Eine Notiz ist eine Seite. Schreiben Sie frei; sie wird beim Tippen auf diesem Gerät gespeichert.';

  @override
  String get howItWorksFindingTitle => 'Finden';

  @override
  String get howItWorksFindingBody =>
      'Die Suche gleicht die Wörter, die Sie eingeben, und den Sinn Ihrer Notizen gleichzeitig ab. Jedes Ergebnis nennt, was es gefunden hat.';

  @override
  String get howItWorksAskingTitle => 'Fragen';

  @override
  String get howItWorksAskingBody =>
      'Ask antwortet aus Ihren eigenen Notizen und zeigt die verwendeten Stellen. Decken Ihre Notizen die Frage nicht ab, sagt es das, statt zu raten.';

  @override
  String get howItWorksTwoWaysTitle => 'Zwei Arten zu antworten';

  @override
  String get howItWorksTwoWaysBody =>
      'Ohne API-Schlüssel wird eine Antwort aus Ihren Notizen extrahiert – Text, der aus dem ausgewählt wurde, was Sie geschrieben haben. Mit Schlüssel schreibt ein Modell die Antwort, mit denselben Quellen. Der Schlüssel ist optional.';

  @override
  String get howItWorksDataTitle => 'Ihre Daten';

  @override
  String get howItWorksDataBody =>
      'Es gibt kein Konto, und Synapse lädt Ihr Notizbuch nicht hoch. Bei aktiver Antwortgenerierung und gespeichertem Schlüssel gehen Ihre Frage und die ausgewählten Passagen an Groq. Die Texterkennung in Bildern nutzt Google ML Kit, das Nutzungs- und Leistungsdaten an Google senden kann.';

  @override
  String get howItWorksSeePrivacy => 'Wo Ihre Notizen und Ihr Schlüssel liegen';

  @override
  String get howItWorksAddKey => 'API-Schlüssel hinzufügen';

  @override
  String get editorItalic => 'Kursiv';

  @override
  String get editorCode => 'Code';

  @override
  String get editorImage => 'Bild';

  @override
  String get editorTags => 'Schlagwörter';

  @override
  String notebookDeleteNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Notizen löschen?',
      one: 'Diese Notiz löschen?',
    );
    return '$_temp0';
  }

  @override
  String notebookDeleteNoteBody(String title) {
    return '„$title“ und seine Indexeinträge werden entfernt. Das lässt sich nicht rückgängig machen.';
  }

  @override
  String notebookDeleteNotesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Notizen und ihre Indexeinträge werden entfernt. Das lässt sich nicht rückgängig machen.',
      one: '1 Notiz und ihre Indexeinträge werden entfernt. Das lässt sich nicht rückgängig machen.',
    );
    return '$_temp0';
  }

  @override
  String get designShare => 'Teilen';

  @override
  String get designThinking => 'Denkt nach…';

  @override
  String designCitedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zitierte Notizen',
      one: '1 zitierte Notiz',
    );
    return '$_temp0';
  }

  @override
  String designCitedPassages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Stellen',
      one: '1 Stelle',
    );
    return '$_temp0';
  }

  @override
  String designImageNotAvailable(String name) {
    return 'Bild nicht verfügbar: $name';
  }

  @override
  String editorPaperTone(String name) {
    return '$name-Papier';
  }

  @override
  String settingsDemoLoaded(int notes, int passages) {
    String _temp0 = intl.Intl.pluralLogic(
      notes,
      locale: localeName,
      other: '$notes Beispielnotizen geladen',
      one: '1 Beispielnotiz geladen',
    );
    String _temp1 = intl.Intl.pluralLogic(
      passages,
      locale: localeName,
      other: '$passages Stellen indexiert',
      one: '1 Stelle indexiert',
    );
    return '$_temp0 und $_temp1. Öffnen Sie den Tab Fragen.';
  }

  @override
  String settingsIndexedPassages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Stellen indexiert.',
      one: '1 Stelle indexiert.',
    );
    return '$_temp0';
  }

  @override
  String settingsIndexedRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Stellen verbleiben.',
      one: '1 Stelle verbleibt.',
    );
    return '$_temp0';
  }

  @override
  String settingsKeySavedModel(String model) {
    return 'Schlüssel gespeichert. Antworten werden von $model geschrieben.';
  }

  @override
  String askSavedDate(String date) {
    return 'Gespeichert am $date';
  }
}
