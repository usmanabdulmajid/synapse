// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appName => 'Synapse';

  @override
  String get navNotes => 'Notes';

  @override
  String get navAsk => 'Demander';

  @override
  String get navSettings => 'Réglages';

  @override
  String get titleNotes => 'Notes';

  @override
  String get titleNote => 'Note';

  @override
  String get titleRelatedNotes => 'Notes liées';

  @override
  String get titleNewNote => 'Nouvelle note';

  @override
  String get titleAsk => 'Demander';

  @override
  String get titleOtherRetrievedNotes => 'Autres notes retrouvées';

  @override
  String get titleSettings => 'Réglages';

  @override
  String get titleAnswerGeneration => 'Génération des réponses';

  @override
  String get titleSearchIndexing => 'Recherche et indexation';

  @override
  String get titleNotebookData => 'Carnet et données';

  @override
  String get titlePrivacyStorage => 'Confidentialité et stockage';

  @override
  String get titleAdvancedDemo => 'Avancé / Démo';

  @override
  String get actionRetry => 'Réessayer';

  @override
  String get actionDelete => 'Supprimer';

  @override
  String notesSelected(int count) {
    return '$count sélectionnée(s)';
  }

  @override
  String get askAddApiKey => 'Ajouter une clé API';

  @override
  String get askAnswerGenerationInactive =>
      'La génération des réponses n’est pas active';

  @override
  String get askEnableAnswerGeneration => 'Activer';

  @override
  String get askAskNotebook => 'Interrogez votre carnet';

  @override
  String get askAskNotesQuestion => 'Posez une question à vos notes';

  @override
  String get askBack => 'Retour';

  @override
  String get askNoOtherRetrievedNotes => 'Aucune autre note retrouvée';

  @override
  String get askTryAgain => 'Réessayer';

  @override
  String get designAnswer => 'Réponse';

  @override
  String get designOpenNote => 'Ouvrir la note';

  @override
  String get designSources => 'Sources';

  @override
  String get editorAttachedImage => 'Image jointe';

  @override
  String get editorCloseImage => 'Fermer l’image';

  @override
  String get editorCloseNote => 'Fermer la note';

  @override
  String get editorDeleteNote => 'Supprimer la note';

  @override
  String get editorLoadingImage => 'Chargement de l’image';

  @override
  String get editorMoreNoteActions => 'Plus d’actions sur la note';

  @override
  String get editorNoteBody => 'Corps de la note';

  @override
  String get editorNoteNotFound => 'Note introuvable';

  @override
  String get editorNoteTitle => 'Titre de la note';

  @override
  String get editorOpenedAtCitedPassage => 'Ouvert au passage cité.';

  @override
  String get editorRemoveImage => 'Retirer l’image';

  @override
  String get editorSeeRelatedNotes => 'Voir les notes liées';

  @override
  String get editorSomethingWentWrong => 'Une erreur est survenue';

  @override
  String get editorTitle => 'Titre';

  @override
  String get editorWriteNote => 'Écrire une note…';

  @override
  String get notebookBack => 'Retour';

  @override
  String get notebookCancel => 'Annuler';

  @override
  String get notebookCloseTagPicker => 'Fermer le sélecteur d’étiquettes';

  @override
  String get notebookDelete => 'Supprimer';

  @override
  String get notebookTags => 'Étiquettes';

  @override
  String get notesAllNotes => 'Toutes les notes';

  @override
  String get notesGot => 'Compris';

  @override
  String get notesNoMatches => 'Aucun résultat';

  @override
  String get notesNoNotesYet => 'Aucune note pour l’instant';

  @override
  String get notesSomethingWentWrong => 'Une erreur est survenue';

  @override
  String get settingsAdvancedDemo => 'Avancé / Démo';

  @override
  String get settingsAndroidIosKeyKeptPlatforms =>
      'Sur Android et iOS, la clé est conservée dans le stockage sécurisé de la plateforme — le Keystore sur Android et le Keychain sur iOS.';

  @override
  String get settingsAnswerGeneration => 'Génération des réponses';

  @override
  String get settingsUseAnswerGeneration =>
      'Utiliser la génération des réponses';

  @override
  String get settingsAnswerGenerationOn =>
      'Activée. Un modèle rédige les réponses avec votre clé enregistrée.';

  @override
  String get settingsAnswerGenerationOnNoKey =>
      'Activée. Enregistrez une clé ci-dessous pour qu’un modèle rédige vos réponses.';

  @override
  String get settingsAnswerGenerationOff =>
      'Désactivée. Les réponses sont extraites de vos notes, même lorsqu’une clé est enregistrée.';

  @override
  String get settingsAnswerGenerationOnePartCanUse =>
      'La génération de réponses peut utiliser le réseau. Sans clé, les réponses sont extraites sur cet appareil. Avec une clé enregistrée et la génération activée, votre question et les passages utilisés pour répondre sont envoyés à Groq. La reconnaissance de texte dans les images utilise Google ML Kit, qui peut envoyer à Google des données d’utilisation et de performance.';

  @override
  String get settingsApiKey => 'Clé API';

  @override
  String get settingsBack => 'Retour';

  @override
  String get settingsBackUpRestoreClearNotes =>
      'Sauvegardez, restaurez ou effacez vos notes.';

  @override
  String get settingsBackupRestore => 'Sauvegarde et restauration';

  @override
  String get settingsBrowserGaveNoPersistentStorageSo =>
      'Ce navigateur n’a accordé aucun stockage persistant : les notes seront perdues à la fermeture de l’onglet.';

  @override
  String get settingsCancel => 'Annuler';

  @override
  String get settingsCheckingIndex => 'Vérification de l’index…';

  @override
  String get settingsChooseFileImport => 'Choisir un fichier à importer';

  @override
  String get settingsChooseHowRepliesAreWritten =>
      'Choisissez comment les réponses sont rédigées.';

  @override
  String get settingsChooseHowSynapseLooks =>
      'Choisissez l’apparence de Synapse';

  @override
  String get settingsClearAllNotes => 'Effacer toutes les notes';

  @override
  String get settingsConfigureNotebook => 'Configurez votre carnet.';

  @override
  String get settingsDark => 'Sombre';

  @override
  String get settingsDeleteAll => 'Tout supprimer';

  @override
  String get settingsDeleteEveryNote => 'Supprimer toutes les notes ?';

  @override
  String get settingsDeleteEveryNoteDeviceCannotBe =>
      'Supprime toutes les notes de cet appareil. Irréversible.';

  @override
  String get settingsDeletesEveryNoteDeviceReplacesThem =>
      'Toutes les notes de cet appareil seront supprimées et remplacées par le carnet d’exemple. Action irréversible.';

  @override
  String get settingsDeletesNotesHereLoadsSamplesInstead =>
      'Supprime les notes présentes et charge les exemples à la place.';

  @override
  String get settingsEmbedAnythingStillWaiting =>
      'Indexer tout ce qui reste en attente.';

  @override
  String get settingsEveryPassageIndexed => 'Chaque passage est indexé';

  @override
  String get settingsExportNotebook => 'Exporter le carnet';

  @override
  String get settingsImportLastExportInstead =>
      'Importer plutôt la dernière exportation';

  @override
  String get settingsIndexNow => 'Indexer maintenant';

  @override
  String get settingsIndexStatus => 'État de l’index';

  @override
  String get settingsIndexStatusUnavailable => 'État de l’index indisponible';

  @override
  String get settingsIndexing => 'Indexation';

  @override
  String get settingsKeepEveryNoteSearchableByMeaning =>
      'Gardez chaque note prête pour la recherche par vecteurs de mots.';

  @override
  String get settingsKeyKeptDevicesSecureStorage =>
      'Sur Android et iOS, la clé est conservée dans le stockage sécurisé de cet appareil. Sur le web, elle est conservée dans le stockage de session et tout code de la page peut la lire. Elle est supprimée à la fermeture de l’onglet.';

  @override
  String get settingsKeySentOnlyProviderChooseSaving =>
      'La clé est envoyée uniquement à Groq. Enregistrer une clé vide la supprime de cet appareil.';

  @override
  String get settingsLight => 'Clair';

  @override
  String get settingsLoadSampleNotes => 'Charger les notes d’exemple';

  @override
  String get settingsManageNotes => 'Gérer les notes';

  @override
  String get settingsNewNotesAreSearchableByKeyword =>
      'Les nouvelles notes sont trouvables par mot-clé immédiatement. L’indexation ajoute un classement par vecteurs de mots qui compare les mots en commun. Il ne comprend pas le sens.';

  @override
  String get settingsNotebookCanLeaveAsOneFile =>
      'Votre carnet peut partir en un seul fichier et revenir tel quel. Tout ce qui est ici reste sur cet appareil.';

  @override
  String get settingsNotebookData => 'Carnet et données';

  @override
  String get settingsNotesAlreadyExistDiffer =>
      'Notes qui existent déjà et diffèrent';

  @override
  String get settingsOnePlainTextFileEveryNote =>
      'Un seul fichier en texte brut avec toutes les notes. Les images sont nommées, pas incluses.';

  @override
  String get settingsOpensDevicesOwnFileChooser =>
      'Ouvre le sélecteur de fichiers de cet appareil.';

  @override
  String get settingsPrivacyStorage => 'Confidentialité et stockage';

  @override
  String get settingsReadFileSynapseSavedMostRecently =>
      'Lire le fichier que Synapse a enregistré le plus récemment.';

  @override
  String get settingsReadingNotes => 'Lecture de vos notes…';

  @override
  String get settingsReadyMadeNotebookTryingApp =>
      'Un carnet prêt à l’emploi pour essayer l’application.';

  @override
  String get settingsRemovesAllNotesFromDeviceIncluding =>
      'Toutes les notes de cet appareil seront supprimées, y compris les notes d’exemple. Action irréversible.';

  @override
  String get settingsReplaceNotebook => 'Remplacer votre carnet ?';

  @override
  String get settingsReplaceNotes => 'Remplacer les notes';

  @override
  String get settingsReplaceSampleNotes => 'Remplacer par les notes d’exemple';

  @override
  String get settingsSampleNotes => 'Notes d’exemple';

  @override
  String get settingsSampleNotesTestingTools =>
      'Notes d’exemple et outils de test.';

  @override
  String get settingsSaveKey => 'Enregistrer la clé';

  @override
  String get settingsSearchIndexing => 'Recherche et indexation';

  @override
  String get settingsSearchMatchesWordsMeaning =>
      'La recherche combine le classement par mots-clés et par vecteurs de mots.';

  @override
  String get settingsStoredDeviceOnlyNeverSentAnywhere =>
      'Stockée sur cet appareil uniquement. Envoyée à Groq uniquement lorsque vous posez une question.';

  @override
  String get settingsSynapseAnswersFromNotesNoKey =>
      'Synapse répond à partir de vos notes sans aucune clé : la réponse est extraite sur cet appareil. Une clé permet à un modèle de rédiger la réponse — toujours à partir de vos notes, et toujours citée.';

  @override
  String get settingsSynapseLocalFirstNotebookKeptDevice =>
      'Synapse privilégie le stockage local. Votre carnet est conservé sur cet appareil. Il n’y a pas de compte Synapse et Synapse n’envoie pas votre carnet.';

  @override
  String get settingsSystem => 'Système';

  @override
  String get settingsTheyAreAlreadySearchableByKeyword =>
      'Elles sont déjà trouvables par mot-clé.';

  @override
  String get settingsToolsTestingDemonstrationsTheseActionsChange =>
      'Outils de test et de démonstration. Ces actions modifient le carnet de cet appareil.';

  @override
  String get settingsVersionImportedOneDiffer =>
      'Votre version et celle qui a été importée diffèrent.';

  @override
  String get settingsWebThereNoSecureStorageAvailable =>
      'Sur le web, une page ne dispose pas d’un stockage sécurisé. La clé est conservée dans le stockage de session et tout code de la page peut la lire. Elle est supprimée à la fermeture de l’onglet. Utilisez une clé limitée, ou aucune clé, sur le web.';

  @override
  String get settingsWhereApiKeyLives => 'Où est conservée votre clé API';

  @override
  String get settingsWhereNotesKeyAreKept =>
      'Où sont conservés vos notes et votre clé.';

  @override
  String get settingsWhereNotesLive => 'Où sont conservées vos notes';

  @override
  String get shellCancel => 'Annuler';

  @override
  String get shellDeleteSelectedNotes => 'Supprimer les notes sélectionnées';

  @override
  String get askEmptyBody =>
      'Les réponses s’appuient uniquement sur vos notes et renvoient aux passages utilisés. Si vos notes ne contiennent pas assez d’informations, on vous le dira au lieu de deviner.';

  @override
  String get notesSearchLabel => 'Rechercher dans vos notes';

  @override
  String get notebookTagPickerLabel => 'Rechercher ou créer une étiquette';

  @override
  String get notebookTagPickerHint => 'Rechercher ou créer une étiquette…';

  @override
  String get designUngrounded =>
      'Vos notes ne répondent pas à cette question. Rien n’a été généré, car la réponse n’aurait pas été tirée de vos notes.';

  @override
  String get designUncited => 'Cette réponse ne cite aucune note.';

  @override
  String get designGroundedCaption =>
      'D’après les informations contenues dans vos notes.';

  @override
  String get editorNoteNotFoundBody =>
      'Cette note ne figure pas dans votre carnet. Elle a peut-être été supprimée, ou le lien est peut-être obsolète.';

  @override
  String get notebookSaveFailedBody =>
      'Une note n’a pas pu être enregistrée : votre dernière modification n’existe que sur la note elle-même. Ouvrez-la et réessayez.';

  @override
  String get notebookNoTagsYet =>
      'Aucune étiquette sur cette note pour l’instant. Saisissez un nom ci-dessus pour en ajouter une.';

  @override
  String get notesSearchEmptyBody =>
      'Saisissez un mot ou une expression. Les résultats sont classés par pertinence et ouvrent la note dont ils proviennent.';

  @override
  String get notesEmptyBody =>
      'Écrivez votre première note. Elle reste sur cet appareil et y est indexée : vous pouvez la rechercher par mot-clé ou par similarité de vecteurs de mots et poser des questions à son sujet, avec des liens vers les passages utilisés.';

  @override
  String get settingsDemoAddsSamples => 'Ajoute les exemples à un carnet vide.';

  @override
  String get notebookNoRelatedYet =>
      'Rien d’autre dans votre carnet ne se rapproche encore de cette note.';

  @override
  String get notebookLookingForRelated => 'Recherche de notes liées…';

  @override
  String get errorGeneric => 'Une erreur est survenue.';

  @override
  String get errorStorage =>
      'Impossible de lire vos notes. Redémarrez l’application.';

  @override
  String get errorNoteNotFound => 'Cette note ne figure pas dans votre carnet.';

  @override
  String get errorNetwork => 'Vous semblez être hors ligne.';

  @override
  String get errorInvalidKey =>
      'Cette clé API a été refusée. Vérifiez-la et réessayez.';

  @override
  String get errorRateLimited =>
      'Le fournisseur a limité le débit. Réessayez dans un instant.';

  @override
  String get errorProvider =>
      'Le fournisseur de modèle a renvoyé une réponse inutilisable.';

  @override
  String get errorEmbeddingMismatch =>
      'Réindexation de vos notes pour un nouveau modèle d’embedding.';

  @override
  String get errorDemoConflict =>
      'Les notes d’exemple n’ont pas pu être ajoutées.';

  @override
  String get errorImagePickCancelled => 'Aucune image n’a été choisie.';

  @override
  String get errorUnreadableAttachment => 'Cette image n’a pas pu être lue.';

  @override
  String get errorAttachmentTooLarge =>
      'Cette image est trop lourde pour être jointe.';

  @override
  String get errorPhotoPermission =>
      'Synapse n’a pas pu ouvrir vos photos. Autorisez l’accès dans les réglages de l’appareil et réessayez.';

  @override
  String get errorTextRecognition =>
      'Le texte n’a pas pu être lu dans cette image.';

  @override
  String get errorNotebookTransfer =>
      'Ce fichier de carnet n’a pas pu être lu.';

  @override
  String get errorExportFailed => 'L’exportation a échoué.';

  @override
  String get errorImportFailed => 'L’importation a échoué.';

  @override
  String get errorExportUnreadable => 'Ce fichier n’a pas pu être lu.';

  @override
  String get errorClearNotes => 'Impossible d’effacer les notes.';

  @override
  String get errorLoadSamples => 'Impossible de charger les exemples.';

  @override
  String get errorIndexingFailed => 'L’indexation a échoué.';

  @override
  String get errorTagsUnreadable => 'Vos étiquettes n’ont pas pu être lues.';

  @override
  String notesSampleLoaded(int count) {
    return '$count notes d’exemple ont été chargées pour avoir de quoi chercher. Ce sont des notes ordinaires : modifiez-les ou supprimez-les librement, ou effacez-les dans Réglages.';
  }

  @override
  String notesPendingIndex(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count passages restent à indexer. Ils sont déjà trouvables par mot-clé.',
      one: '1 passage reste à indexer. Il est déjà trouvable par mot-clé.',
    );
    return '$_temp0';
  }

  @override
  String notesNoMatchesBody(String query) {
    return 'Rien dans vos notes ne correspond à « $query ». Essayez d’autres mots, ou une phrase dont vous vous souvenez.';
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
      other: '$count étiquettes',
      one: '1 étiquette',
    );
    return '$_temp0';
  }

  @override
  String settingsPendingIndexTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passages à indexer',
      one: '1 passage à indexer',
    );
    return '$_temp0';
  }

  @override
  String notebookCreateTag(String name) {
    return 'Créer #$name';
  }

  @override
  String notebookRemoveTag(String name) {
    return 'Retirer #$name';
  }

  @override
  String settingsDeletedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes supprimées.',
      one: '1 note supprimée.',
    );
    return '$_temp0';
  }

  @override
  String get editorImageUnavailable => 'Image indisponible';

  @override
  String get editorImageUnreadable => 'L’image n’a pas pu être lue.';

  @override
  String get editorImageNotShown =>
      'Image indisponible : cette image n’a pas pu être affichée.';

  @override
  String settingsReplyModel(String model, String baseUrl) {
    return 'Avec une clé enregistrée, les réponses sont rédigées par $model via $baseUrl.';
  }

  @override
  String designCitationLabel(int marker) {
    return 'Citation $marker';
  }

  @override
  String get settingsThisFile => 'Ce fichier';

  @override
  String settingsPlanLine(String fileName, String summary) {
    return '$fileName : $summary';
  }

  @override
  String settingsReplaceConflict(String title) {
    return 'Remplacer « $title » par la version importée';
  }

  @override
  String settingsImagesNamed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ce fichier nomme $count images et ne les inclut pas.',
      one: 'Ce fichier nomme 1 image et ne l’inclut pas.',
    );
    return '$_temp0';
  }

  @override
  String settingsUnchangedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes sont déjà identiques et ne sont pas modifiées.',
      one: '1 note est déjà identique et n’est pas modifiée.',
    );
    return '$_temp0';
  }

  @override
  String settingsImportCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes',
      one: '1 note',
    );
    return 'Importer $_temp0';
  }

  @override
  String settingsWouldExport(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes',
      one: '1 note',
    );
    return 'Cela exporterait $_temp0.';
  }

  @override
  String settingsPlanAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nouvelles notes seraient ajoutées.',
      one: '1 nouvelle note serait ajoutée.',
    );
    return '$_temp0';
  }

  @override
  String settingsPlanUnchanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes sont déjà identiques.',
      one: '1 note est déjà identique.',
    );
    return '$_temp0';
  }

  @override
  String settingsPlanConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes existent et diffèrent — choisissez ci-dessous.',
      one: '1 note existe et diffère — choisissez ci-dessous.',
    );
    return '$_temp0';
  }

  @override
  String get settingsPlanNoNotes => 'Ce fichier ne contient aucune note.';

  @override
  String settingsMissingFields(String fields) {
    return 'Ce fichier ne contient pas : $fields.';
  }

  @override
  String settingsExportedAs(int count, String fileName) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes exportées dans $fileName.',
      one: '1 note exportée dans $fileName.',
    );
    return '$_temp0';
  }

  @override
  String settingsExportedImagesOmitted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count images y sont nommées mais ne sont pas incluses.',
      one: '1 image y est nommée mais n’est pas incluse.',
    );
    return '$_temp0';
  }

  @override
  String settingsImportedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes importées.',
      one: '1 note importée.',
    );
    return '$_temp0';
  }

  @override
  String settingsReplacedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes remplacées.',
      one: '1 note remplacée.',
    );
    return '$_temp0';
  }

  @override
  String get settingsNothingWritten => 'Rien n’a été écrit.';

  @override
  String settingsConflictsKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes en conflit ont été laissées telles quelles.',
      one: '1 note en conflit a été laissée telle quelle.',
    );
    return '$_temp0';
  }

  @override
  String settingsImagesOmitted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count images de ce fichier n’ont pas été incluses.',
      one: '1 image de ce fichier n’a pas été incluse.',
    );
    return '$_temp0';
  }

  @override
  String get editorUntitledNote => 'Note sans titre';

  @override
  String get titleLanguage => 'Langue';

  @override
  String get settingsLanguage => 'Langue';

  @override
  String get settingsLanguageSubtitle => 'La langue que parle Synapse.';

  @override
  String languageSystemSubtitle(String language) {
    return 'Selon votre appareil : $language';
  }

  @override
  String languageExplanation(int count) {
    return 'Synapse est disponible en $count langues. L’interface, ainsi que le format des nombres et des dates, suivent la langue que vous choisissez.';
  }

  @override
  String get askAskQuestionSeePassagesBehindIts =>
      'Posez une question pour voir les passages qui étayent la réponse.';

  @override
  String get askNoteUnavailable => 'Note indisponible';

  @override
  String get askThereNoOtherRetrievedPassagesAnswer =>
      'Aucun autre passage retrouvé pour cette réponse.';

  @override
  String get designAddNote => 'Ajouter une note';

  @override
  String get designCited => 'Non citée';

  @override
  String get designCitedNote => 'Note citée';

  @override
  String get designDeselectNote => 'Désélectionner la note';

  @override
  String get designNewNote => 'Nouvelle note';

  @override
  String get designRetrievedNote => 'Note retrouvée';

  @override
  String get designSelectNote => 'Sélectionner la note';

  @override
  String get editorBulletedList => 'Liste à puces';

  @override
  String get editorEditNote => 'Modifier la note';

  @override
  String get editorEditingToolbar => 'Barre de mise en forme';

  @override
  String get editorNoteCouldSavedTextStillHere =>
      'Votre note n’a pas pu être enregistrée. Votre texte est toujours là — réessayez.';

  @override
  String get editorNumberedList => 'Liste numérotée';

  @override
  String get editorPaperColour => 'Couleur du papier';

  @override
  String get editorReadNote => 'Lire la note';

  @override
  String get editorSavedNotebook => 'Enregistré dans votre carnet.';

  @override
  String get notebookDeleteNote => 'Supprimer cette note ?';

  @override
  String get notebookNearlySameNote => 'Presque identique à cette note';

  @override
  String get notesCloseSearch => 'Fermer la recherche';

  @override
  String get notesDeleteFailed =>
      'Impossible de supprimer cette note. Votre note est toujours là.';

  @override
  String get notesDeselectNote => 'Désélectionner la note';

  @override
  String get notesSelectNote => 'Sélectionner la note';

  @override
  String get settingsAskingDeviceFile => 'Demande d’un fichier à cet appareil…';

  @override
  String get settingsDeviceWritingReadingSearchingNotes =>
      'Sur cet appareil. Écrire, lire et chercher vos notes fonctionne sans réseau. Vos notes ne sont pas envoyées.';

  @override
  String get settingsHideKey => 'Masquer la clé';

  @override
  String get settingsKeyRemovedAnswersWillExtractedFrom =>
      'Clé supprimée. Les réponses seront extraites de vos notes.';

  @override
  String get settingsKeySavedDevice =>
      'Une clé est enregistrée sur cet appareil.';

  @override
  String get settingsNoKeySavedAnswersExtractedFrom =>
      'Aucune clé enregistrée. Les réponses sont extraites de vos notes.';

  @override
  String get settingsNothingWaitingIndexed => 'Rien n’attendait d’être indexé.';

  @override
  String get settingsReadingLastExportSynapseSaved =>
      'Lecture de la dernière exportation enregistrée par Synapse…';

  @override
  String get settingsShowKey => 'Afficher la clé';

  @override
  String designUngroundedBody(int count, String markers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Une partie de cette réponse cite des passages $markers qui ne figuraient pas dans les notes explorées. Considérez ces affirmations comme non étayées.',
      one:
          'Une partie de cette réponse cite un passage $markers qui ne figurait pas dans les notes explorées. Considérez ces affirmations comme non étayées.',
    );
    return '$_temp0';
  }

  @override
  String designViewOtherNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Voir $count autres notes retrouvées',
      one: 'Voir 1 autre note retrouvée',
    );
    return '$_temp0';
  }

  @override
  String get askAnswerIncompleteBody =>
      'La réponse ne s’est pas terminée : aucun passage retrouvé à afficher.';

  @override
  String get askAllPassagesInSourcesBody =>
      'Tous les passages retrouvés pour cette réponse figurent déjà dans Sources.';

  @override
  String settingsBrowserStorageBody(String mode) {
    return 'Sur cet appareil, avec le stockage « $mode » du navigateur.';
  }

  @override
  String get settingsNothingUploadedBody => 'Vos notes ne sont pas envoyées.';

  @override
  String get editorBold => 'Gras';

  @override
  String get editorHeading => 'Titre';

  @override
  String get editorChecklist => 'Liste de tâches';

  @override
  String get designUncitedBody =>
      'Cette réponse ne cite aucun passage : impossible de la rattacher à une note.';

  @override
  String get settingsAppearance => 'Apparence';

  @override
  String get titleHowItWorks => 'Comment Synapse fonctionne';

  @override
  String get settingsHowItWorks => 'Comment Synapse fonctionne';

  @override
  String get settingsHowItWorksSubtitle =>
      'Écrire, trouver et demander, en une page.';

  @override
  String get languageSystemDefault => 'Par défaut du système';

  @override
  String get askAnswering => 'Réponse en cours';

  @override
  String get askSubmit => 'Demander';

  @override
  String get askGeneratedWithKey => 'Généré avec votre clé API';

  @override
  String get askExtractedFromNotes => 'Extrait de vos notes';

  @override
  String get notesLibraryTitle => 'Votre bibliothèque';

  @override
  String notesLibraryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes',
      one: '1 note',
    );
    return '$_temp0';
  }

  @override
  String get notesSearchAction => 'Rechercher';

  @override
  String get matchByKeywords => 'Trouvé par mots-clés';

  @override
  String get matchByMeaning => 'Trouvé par vecteurs de mots';

  @override
  String get matchByBoth => 'Trouvé par les deux';

  @override
  String get matchFallback => 'Trouvé';

  @override
  String get howItWorksIntro =>
      'Un carnet qui reste sur cet appareil et peut répondre à des questions sur ce que vous avez écrit.';

  @override
  String get howItWorksWritingTitle => 'Écrire';

  @override
  String get howItWorksWritingBody =>
      'Une note est une page. Écrivez librement ; elle s’enregistre au fil de la frappe, sur cet appareil.';

  @override
  String get howItWorksFindingTitle => 'Trouver';

  @override
  String get howItWorksFindingBody =>
      'La recherche croise les mots que vous tapez et le sens de ce que vous avez écrit, en même temps. Chaque résultat indique lequel l’a trouvé.';

  @override
  String get howItWorksAskingTitle => 'Demander';

  @override
  String get howItWorksAskingBody =>
      'Ask répond à partir de vos propres notes et montre les passages utilisés. Si vos notes ne couvrent pas la question, il le dit au lieu de deviner.';

  @override
  String get howItWorksTwoWaysTitle => 'Deux façons de répondre';

  @override
  String get howItWorksTwoWaysBody =>
      'Sans clé API, une réponse est extraite de vos notes — du texte choisi parmi ce que vous avez écrit. Avec une clé, un modèle rédige la réponse, avec les mêmes sources affichées. La clé est facultative.';

  @override
  String get howItWorksDataTitle => 'Vos données';

  @override
  String get howItWorksDataBody =>
      'Il n’y a pas de compte et Synapse n’envoie pas votre carnet. Avec la génération activée et une clé enregistrée, votre question et les passages sélectionnés sont envoyés à Groq. La reconnaissance de texte dans les images utilise Google ML Kit, qui peut envoyer à Google des données d’utilisation et de performance.';

  @override
  String get howItWorksSeePrivacy => 'Où sont conservés vos notes et votre clé';

  @override
  String get howItWorksAddKey => 'Ajouter une clé API';

  @override
  String get editorItalic => 'Italique';

  @override
  String get editorCode => 'Code';

  @override
  String get editorImage => 'Image';

  @override
  String get editorTags => 'Étiquettes';

  @override
  String notebookDeleteNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimer $count notes ?',
      one: 'Supprimer cette note ?',
    );
    return '$_temp0';
  }

  @override
  String notebookDeleteNoteBody(String title) {
    return '« $title » et ses entrées d’index seront supprimés. Cette action est irréversible.';
  }

  @override
  String notebookDeleteNotesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count notes et leurs entrées d’index seront supprimées. Cette action est irréversible.',
      one: '1 note et ses entrées d’index seront supprimées. Cette action est irréversible.',
    );
    return '$_temp0';
  }

  @override
  String get designShare => 'Partager';

  @override
  String get designThinking => 'Réflexion…';

  @override
  String designCitedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes citées',
      one: '1 note citée',
    );
    return '$_temp0';
  }

  @override
  String designCitedPassages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passages',
      one: '1 passage',
    );
    return '$_temp0';
  }

  @override
  String designImageNotAvailable(String name) {
    return 'Image indisponible : $name';
  }

  @override
  String editorPaperTone(String name) {
    return 'Papier $name';
  }

  @override
  String settingsDemoLoaded(int notes, int passages) {
    String _temp0 = intl.Intl.pluralLogic(
      notes,
      locale: localeName,
      other: '$notes notes d’exemple chargées',
      one: '1 note d’exemple chargée',
    );
    String _temp1 = intl.Intl.pluralLogic(
      passages,
      locale: localeName,
      other: '$passages passages indexés',
      one: '1 passage indexé',
    );
    return '$_temp0 et $_temp1. Ouvrez l’onglet Demander.';
  }

  @override
  String settingsIndexedPassages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passages indexés.',
      one: '1 passage indexé.',
    );
    return '$_temp0';
  }

  @override
  String settingsIndexedRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passages restants.',
      one: '1 passage restant.',
    );
    return '$_temp0';
  }

  @override
  String settingsKeySavedModel(String model) {
    return 'Clé enregistrée. Les réponses seront rédigées par $model.';
  }

  @override
  String askSavedDate(String date) {
    return 'Enregistrée le $date';
  }
}
