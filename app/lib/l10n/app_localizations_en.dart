// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Synapse';

  @override
  String get navNotes => 'Notes';

  @override
  String get navAsk => 'Ask';

  @override
  String get navSettings => 'Settings';

  @override
  String get titleNotes => 'Notes';

  @override
  String get titleNote => 'Note';

  @override
  String get titleRelatedNotes => 'Related notes';

  @override
  String get titleNewNote => 'New note';

  @override
  String get titleAsk => 'Ask';

  @override
  String get titleOtherRetrievedNotes => 'Other Retrieved Notes';

  @override
  String get titleSettings => 'Settings';

  @override
  String get titleAnswerGeneration => 'Answer generation';

  @override
  String get titleSearchIndexing => 'Search & indexing';

  @override
  String get titleNotebookData => 'Notebook & data';

  @override
  String get titlePrivacyStorage => 'Privacy & storage';

  @override
  String get titleAdvancedDemo => 'Advanced / Demo';

  @override
  String get actionRetry => 'Try again';

  @override
  String get actionDelete => 'Delete';

  @override
  String notesSelected(int count) {
    return '$count selected';
  }

  @override
  String get askAddApiKey => 'Add API key';

  @override
  String get askAnswerGenerationInactive => 'Answer generation is not active';

  @override
  String get askEnableAnswerGeneration => 'Enable';

  @override
  String get askAskNotebook => 'Ask your notebook';

  @override
  String get askAskNotesQuestion => 'Ask your notes a question';

  @override
  String get askBack => 'Back';

  @override
  String get askNoOtherRetrievedNotes => 'No other retrieved notes';

  @override
  String get askTryAgain => 'Try again';

  @override
  String get designAnswer => 'Answer';

  @override
  String get designOpenNote => 'Open note';

  @override
  String get designSources => 'Sources';

  @override
  String get editorAttachedImage => 'Attached image';

  @override
  String get editorCloseImage => 'Close image';

  @override
  String get editorCloseNote => 'Close note';

  @override
  String get editorDeleteNote => 'Delete note';

  @override
  String get editorLoadingImage => 'Loading image';

  @override
  String get editorMoreNoteActions => 'More note actions';

  @override
  String get editorNoteBody => 'Note body';

  @override
  String get editorNoteNotFound => 'Note not found';

  @override
  String get editorNoteTitle => 'Note title';

  @override
  String get editorOpenedAtCitedPassage => 'Opened at the cited passage.';

  @override
  String get editorRemoveImage => 'Remove image';

  @override
  String get editorSeeRelatedNotes => 'See related notes';

  @override
  String get editorSomethingWentWrong => 'Something went wrong';

  @override
  String get editorTitle => 'Title';

  @override
  String get editorWriteNote => 'Write a note…';

  @override
  String get notebookBack => 'Back';

  @override
  String get notebookCancel => 'Cancel';

  @override
  String get notebookCloseTagPicker => 'Close the tag picker';

  @override
  String get notebookDelete => 'Delete';

  @override
  String get notebookTags => 'Tags';

  @override
  String get notesAllNotes => 'All notes';

  @override
  String get notesGot => 'Got it';

  @override
  String get notesNoMatches => 'No matches';

  @override
  String get notesNoNotesYet => 'No notes yet';

  @override
  String get notesSomethingWentWrong => 'Something went wrong';

  @override
  String get settingsAdvancedDemo => 'Advanced / Demo';

  @override
  String get settingsAndroidIosKeyKeptPlatforms =>
      'On Android and iOS, the key is kept in the platform\'s secure storage — the Keystore on Android and the Keychain on iOS.';

  @override
  String get settingsAnswerGeneration => 'Answer generation';

  @override
  String get settingsUseAnswerGeneration => 'Use answer generation';

  @override
  String get settingsAnswerGenerationOn =>
      'On. Answers are written by a model with your saved key.';

  @override
  String get settingsAnswerGenerationOnNoKey =>
      'On. Save a key below to have a model write your answers.';

  @override
  String get settingsAnswerGenerationOff =>
      'Off. Answers are extracted from your notes, even when a key is saved.';

  @override
  String get settingsAnswerGenerationOnePartCanUse =>
      'Answer generation can use the network. Without a key, answers are extracted on this device. With a key saved and answer generation on, your question and the passages used to answer it are sent to Groq. Image text recognition uses Google ML Kit, which can send usage and performance data to Google.';

  @override
  String get settingsApiKey => 'API key';

  @override
  String get settingsBack => 'Back';

  @override
  String get settingsBackUpRestoreClearNotes =>
      'Back up, restore, or clear your notes.';

  @override
  String get settingsBackupRestore => 'Backup & restore';

  @override
  String get settingsBrowserGaveNoPersistentStorageSo =>
      'This browser gave no persistent storage, so notes will be lost when the tab closes.';

  @override
  String get settingsCancel => 'Cancel';

  @override
  String get settingsCheckingIndex => 'Checking index…';

  @override
  String get settingsChooseFileImport => 'Choose a file to import';

  @override
  String get settingsChooseHowRepliesAreWritten =>
      'Choose how replies are written.';

  @override
  String get settingsChooseHowSynapseLooks => 'Choose how Synapse looks';

  @override
  String get settingsClearAllNotes => 'Clear all notes';

  @override
  String get settingsConfigureNotebook => 'Configure your notebook.';

  @override
  String get settingsDark => 'Dark';

  @override
  String get settingsDeleteAll => 'Delete all';

  @override
  String get settingsDeleteEveryNote => 'Delete every note?';

  @override
  String get settingsDeleteEveryNoteDeviceCannotBe =>
      'Delete every note on this device. Cannot be undone.';

  @override
  String get settingsDeletesEveryNoteDeviceReplacesThem =>
      'This deletes every note on this device and replaces them with the sample notebook. It cannot be undone.';

  @override
  String get settingsDeletesNotesHereLoadsSamplesInstead =>
      'Deletes the notes here and loads the samples instead.';

  @override
  String get settingsEmbedAnythingStillWaiting =>
      'Embed anything still waiting.';

  @override
  String get settingsEveryPassageIndexed => 'Every passage is indexed';

  @override
  String get settingsExportNotebook => 'Export notebook';

  @override
  String get settingsImportLastExportInstead =>
      'Import the last export instead';

  @override
  String get settingsIndexNow => 'Index now';

  @override
  String get settingsIndexStatus => 'Index status';

  @override
  String get settingsIndexStatusUnavailable => 'Index status unavailable';

  @override
  String get settingsIndexing => 'Indexing';

  @override
  String get settingsKeepEveryNoteSearchableByMeaning =>
      'Keep every note ready for word-vector search.';

  @override
  String get settingsKeyKeptDevicesSecureStorage =>
      'On Android and iOS, the key is kept in this device\'s secure storage. On the web, it is kept in session storage and is readable by anything running on that page. It is removed when the tab closes.';

  @override
  String get settingsKeySentOnlyProviderChooseSaving =>
      'The key is sent only to Groq. Saving an empty key removes it from this device.';

  @override
  String get settingsLight => 'Light';

  @override
  String get settingsLoadSampleNotes => 'Load sample notes';

  @override
  String get settingsManageNotes => 'Manage notes';

  @override
  String get settingsNewNotesAreSearchableByKeyword =>
      'New notes are searchable by keyword immediately. Indexing adds a word-vector ranking that compares shared words. It does not understand meaning.';

  @override
  String get settingsNotebookCanLeaveAsOneFile =>
      'Your notebook can leave as one file and come back the same way. Everything here stays on this device.';

  @override
  String get settingsNotebookData => 'Notebook & data';

  @override
  String get settingsNotesAlreadyExistDiffer =>
      'Notes that already exist and differ';

  @override
  String get settingsOnePlainTextFileEveryNote =>
      'One plain-text file of every note. Images are named, not included.';

  @override
  String get settingsOpensDevicesOwnFileChooser =>
      'Opens this device\'s own file chooser.';

  @override
  String get settingsPrivacyStorage => 'Privacy & storage';

  @override
  String get settingsReadFileSynapseSavedMostRecently =>
      'Read the file Synapse saved most recently.';

  @override
  String get settingsReadingNotes => 'Reading your notes…';

  @override
  String get settingsReadyMadeNotebookTryingApp =>
      'A ready-made notebook for trying the app.';

  @override
  String get settingsRemovesAllNotesFromDeviceIncluding =>
      'This removes all notes from this device, including any sample notes. It cannot be undone.';

  @override
  String get settingsReplaceNotebook => 'Replace your notebook?';

  @override
  String get settingsReplaceNotes => 'Replace notes';

  @override
  String get settingsReplaceSampleNotes => 'Replace with sample notes';

  @override
  String get settingsSampleNotes => 'Sample notes';

  @override
  String get settingsSampleNotesTestingTools =>
      'Sample notes and testing tools.';

  @override
  String get settingsSaveKey => 'Save key';

  @override
  String get settingsSearchIndexing => 'Search & indexing';

  @override
  String get settingsSearchMatchesWordsMeaning =>
      'Search combines keyword and word-vector rankings.';

  @override
  String get settingsStoredDeviceOnlyNeverSentAnywhere =>
      'Stored on this device only. Sent only to Groq when you ask a question.';

  @override
  String get settingsSynapseAnswersFromNotesNoKey =>
      'Synapse answers from your notes with no key at all: the reply is extracted on this device. A key lets a model write the reply instead — still built only from your notes, and still cited.';

  @override
  String get settingsSynapseLocalFirstNotebookKeptDevice =>
      'Synapse works locally first. Your notebook is kept on this device. There is no Synapse account, and Synapse does not upload your notebook.';

  @override
  String get settingsSystem => 'System';

  @override
  String get settingsTheyAreAlreadySearchableByKeyword =>
      'They are already searchable by keyword.';

  @override
  String get settingsToolsTestingDemonstrationsTheseActionsChange =>
      'Tools for testing and demonstrations. These actions change the notebook on this device.';

  @override
  String get settingsVersionImportedOneDiffer =>
      'Your version and the imported one differ.';

  @override
  String get settingsWebThereNoSecureStorageAvailable =>
      'On the web, there is no secure storage available to a page. The key is kept in session storage and is readable by anything running on that page. It is removed when the tab closes. Use a restricted key, or no key, on the web.';

  @override
  String get settingsWhereApiKeyLives => 'Where your API key lives';

  @override
  String get settingsWhereNotesKeyAreKept =>
      'Where your notes and key are kept.';

  @override
  String get settingsWhereNotesLive => 'Where your notes live';

  @override
  String get shellCancel => 'Cancel';

  @override
  String get shellDeleteSelectedNotes => 'Delete selected notes';

  @override
  String get askEmptyBody =>
      'Answers are based solely on your notes, with links to the passages an answer used. If your notes do not contain enough information to answer a question, you will be told instead of given a guess.';

  @override
  String get notesSearchLabel => 'Search your notes';

  @override
  String get notebookTagPickerLabel => 'Search or create a tag';

  @override
  String get notebookTagPickerHint => 'Search or create a tag…';

  @override
  String get designUngrounded =>
      'Your notes do not answer this. Nothing was generated, because the answer would not have come from them.';

  @override
  String get designUncited => 'No notes were cited by this answer.';

  @override
  String get designGroundedCaption => 'Based on information in your notes.';

  @override
  String get editorNoteNotFoundBody =>
      'This note is not in your notebook. It may have been deleted, or the link may be out of date.';

  @override
  String get notebookSaveFailedBody =>
      'A note could not be saved, so your last edit is only on the note itself. Open it and try again.';

  @override
  String get notebookNoTagsYet =>
      'No tags on this note yet. Type a name above to add one.';

  @override
  String get notesSearchEmptyBody =>
      'Type a word or a phrase. Results are ranked by relevance and open the note they came from.';

  @override
  String get notesEmptyBody =>
      'Write your first note. It stays on this device and is indexed here, so you can search it by keyword or by word-vector similarity, and ask questions about it with links to the passages an answer used.';

  @override
  String get settingsDemoAddsSamples =>
      'Adds the samples to an empty notebook.';

  @override
  String get notebookNoRelatedYet =>
      'Nothing else in your notebook is close to this note yet.';

  @override
  String get notebookLookingForRelated => 'Looking for related notes…';

  @override
  String get errorGeneric => 'Something went wrong.';

  @override
  String get errorStorage => 'Could not read your notes. Restart the app.';

  @override
  String get errorNoteNotFound => 'That note is not in your notebook.';

  @override
  String get errorNetwork => 'You appear to be offline.';

  @override
  String get errorInvalidKey =>
      'That API key was rejected. Check it and retry.';

  @override
  String get errorRateLimited =>
      'Rate limited by the provider. Try again shortly.';

  @override
  String get errorProvider => 'The model provider returned an unusable reply.';

  @override
  String get errorEmbeddingMismatch =>
      'Re-indexing your notes for a new embedder.';

  @override
  String get errorDemoConflict => 'The sample notes could not be added.';

  @override
  String get errorImagePickCancelled => 'No image was chosen.';

  @override
  String get errorUnreadableAttachment => 'That image could not be read.';

  @override
  String get errorAttachmentTooLarge => 'That image is too large to attach.';

  @override
  String get errorPhotoPermission =>
      'Synapse could not open your photos. Allow access in Settings and try again.';

  @override
  String get errorTextRecognition => 'Text could not be read from that image.';

  @override
  String get errorNotebookTransfer => 'That notebook file could not be read.';

  @override
  String get errorExportFailed => 'The export failed.';

  @override
  String get errorImportFailed => 'The import failed.';

  @override
  String get errorExportUnreadable => 'That file could not be read.';

  @override
  String get errorClearNotes => 'Could not clear the notes.';

  @override
  String get errorLoadSamples => 'Could not load the samples.';

  @override
  String get errorIndexingFailed => 'Indexing failed.';

  @override
  String get errorTagsUnreadable => 'Your tags could not be read.';

  @override
  String notesSampleLoaded(int count) {
    return 'Loaded $count sample notes so there is something to search. They are ordinary notes — edit or delete them freely, or clear them from Settings.';
  }

  @override
  String notesPendingIndex(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count passages still to be indexed. They are searchable by keyword now.',
      one: '1 passage still to be indexed. It is searchable by keyword now.',
    );
    return '$_temp0';
  }

  @override
  String notesNoMatchesBody(String query) {
    return 'Nothing in your notes matches “$query”. Try different words, or a phrase you remember writing.';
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
      other: '$count tags',
      one: '1 tag',
    );
    return '$_temp0';
  }

  @override
  String settingsPendingIndexTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passages still to index',
      one: '1 passage still to index',
    );
    return '$_temp0';
  }

  @override
  String notebookCreateTag(String name) {
    return 'Create #$name';
  }

  @override
  String notebookRemoveTag(String name) {
    return 'Remove #$name';
  }

  @override
  String settingsDeletedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Deleted $count notes.',
      one: 'Deleted 1 note.',
    );
    return '$_temp0';
  }

  @override
  String get editorImageUnavailable => 'Image not available';

  @override
  String get editorImageUnreadable => 'The image could not be read.';

  @override
  String get editorImageNotShown =>
      'Image not available: this image could not be shown.';

  @override
  String settingsReplyModel(String model, String baseUrl) {
    return 'With a key saved, replies are written by $model via $baseUrl.';
  }

  @override
  String designCitationLabel(int marker) {
    return 'Citation $marker';
  }

  @override
  String get settingsThisFile => 'This file';

  @override
  String settingsPlanLine(String fileName, String summary) {
    return '$fileName: $summary';
  }

  @override
  String settingsReplaceConflict(String title) {
    return 'Replace “$title” with the imported version';
  }

  @override
  String settingsImagesNamed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'This file names $count images and does not include them.',
      one: 'This file names 1 image and does not include it.',
    );
    return '$_temp0';
  }

  @override
  String settingsUnchangedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes are already the same and are left alone.',
      one: '1 note is already the same and is left alone.',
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
    return 'Import $_temp0';
  }

  @override
  String settingsWouldExport(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes',
      one: '1 note',
    );
    return 'This would export $_temp0.';
  }

  @override
  String settingsPlanAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new notes would be added.',
      one: '1 new note would be added.',
    );
    return '$_temp0';
  }

  @override
  String settingsPlanUnchanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes are already the same.',
      one: '1 note is already the same.',
    );
    return '$_temp0';
  }

  @override
  String settingsPlanConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes exist and differ — choose below.',
      one: '1 note exists and differs — choose below.',
    );
    return '$_temp0';
  }

  @override
  String get settingsPlanNoNotes => 'This file holds no notes.';

  @override
  String settingsMissingFields(String fields) {
    return 'This file does not carry: $fields.';
  }

  @override
  String settingsExportedAs(int count, String fileName) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Exported $count notes as $fileName.',
      one: 'Exported 1 note as $fileName.',
    );
    return '$_temp0';
  }

  @override
  String settingsExportedImagesOmitted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count images are named in it but not included.',
      one: '1 image is named in it but not included.',
    );
    return '$_temp0';
  }

  @override
  String settingsImportedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $count notes.',
      one: 'Imported 1 note.',
    );
    return '$_temp0';
  }

  @override
  String settingsReplacedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Replaced $count notes.',
      one: 'Replaced 1 note.',
    );
    return '$_temp0';
  }

  @override
  String get settingsNothingWritten => 'Nothing was written.';

  @override
  String settingsConflictsKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count conflicting notes were left as they are.',
      one: '1 conflicting note was left as it is.',
    );
    return '$_temp0';
  }

  @override
  String settingsImagesOmitted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count images in this file were not included.',
      one: '1 image in this file was not included.',
    );
    return '$_temp0';
  }

  @override
  String get editorUntitledNote => 'Untitled note';

  @override
  String get titleLanguage => 'Language';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageSubtitle => 'The language Synapse speaks.';

  @override
  String languageSystemSubtitle(String language) {
    return 'Following your device: $language';
  }

  @override
  String languageExplanation(int count) {
    return 'Synapse is available in $count languages. The interface, and the formatting of numbers and dates, follow the language you choose.';
  }

  @override
  String get askAskQuestionSeePassagesBehindIts =>
      'Ask a question to see the passages behind its answer.';

  @override
  String get askNoteUnavailable => 'Note unavailable';

  @override
  String get askThereNoOtherRetrievedPassagesAnswer =>
      'There are no other retrieved passages for this answer.';

  @override
  String get designAddNote => 'Add note';

  @override
  String get designCited => 'Not cited';

  @override
  String get designCitedNote => 'Cited note';

  @override
  String get designDeselectNote => 'Deselect note';

  @override
  String get designNewNote => 'New note';

  @override
  String get designRetrievedNote => 'Retrieved note';

  @override
  String get designSelectNote => 'Select note';

  @override
  String get editorBulletedList => 'Bulleted list';

  @override
  String get editorEditNote => 'Edit note';

  @override
  String get editorEditingToolbar => 'Editing toolbar';

  @override
  String get editorNoteCouldSavedTextStillHere =>
      'Your note could not be saved. Your text is still here — try again.';

  @override
  String get editorNumberedList => 'Numbered list';

  @override
  String get editorPaperColour => 'Paper colour';

  @override
  String get editorReadNote => 'Read note';

  @override
  String get editorSavedNotebook => 'Saved to your notebook.';

  @override
  String get notebookDeleteNote => 'Delete this note?';

  @override
  String get notebookNearlySameNote => 'Nearly the same as this note';

  @override
  String get notesCloseSearch => 'Close search';

  @override
  String get notesDeleteFailed =>
      'Could not delete that note. Your note is still here.';

  @override
  String get notesDeselectNote => 'Deselect note';

  @override
  String get notesSelectNote => 'Select note';

  @override
  String get settingsAskingDeviceFile => 'Asking this device for a file…';

  @override
  String get settingsDeviceWritingReadingSearchingNotes =>
      'On this device. Writing, reading and searching your notes work without a network. Your notes are not uploaded.';

  @override
  String get settingsHideKey => 'Hide key';

  @override
  String get settingsKeyRemovedAnswersWillExtractedFrom =>
      'Key removed. Answers will be extracted from your notes.';

  @override
  String get settingsKeySavedDevice => 'A key is saved on this device.';

  @override
  String get settingsNoKeySavedAnswersExtractedFrom =>
      'No key saved. Answers are extracted from your notes.';

  @override
  String get settingsNothingWaitingIndexed =>
      'Nothing was waiting to be indexed.';

  @override
  String get settingsReadingLastExportSynapseSaved =>
      'Reading the last export Synapse saved…';

  @override
  String get settingsShowKey => 'Show key';

  @override
  String designUngroundedBody(int count, String markers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Part of this answer cites passages $markers that were never in the notes searched. Treat those claims as unsupported.',
      one:
          'Part of this answer cites a passage $markers that was never in the notes searched. Treat those claims as unsupported.',
    );
    return '$_temp0';
  }

  @override
  String designViewOtherNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'View $count other retrieved notes',
      one: 'View 1 other retrieved note',
    );
    return '$_temp0';
  }

  @override
  String get askAnswerIncompleteBody =>
      'The answer did not finish, so there are no retrieved passages to show.';

  @override
  String get askAllPassagesInSourcesBody =>
      'All the retrieved passages used for this answer are already shown in Sources.';

  @override
  String settingsBrowserStorageBody(String mode) {
    return 'On this device, using the browser’s “$mode” storage.';
  }

  @override
  String get settingsNothingUploadedBody => 'Your notes are not uploaded.';

  @override
  String get editorBold => 'Bold';

  @override
  String get editorHeading => 'Heading';

  @override
  String get editorChecklist => 'Checklist';

  @override
  String get designUncitedBody =>
      'This answer cites no passage, so it cannot be traced back to a note.';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get titleHowItWorks => 'How Synapse works';

  @override
  String get settingsHowItWorks => 'How Synapse works';

  @override
  String get settingsHowItWorksSubtitle =>
      'Writing, finding and asking, in one page.';

  @override
  String get languageSystemDefault => 'System default';

  @override
  String get askAnswering => 'Answering';

  @override
  String get askSubmit => 'Ask';

  @override
  String get askGeneratedWithKey => 'Generated with your API key';

  @override
  String get askExtractedFromNotes => 'Extracted from your notes';

  @override
  String get notesLibraryTitle => 'Your library';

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
  String get notesSearchAction => 'Search';

  @override
  String get matchByKeywords => 'Matched by keywords';

  @override
  String get matchByMeaning => 'Matched by word vectors';

  @override
  String get matchByBoth => 'Matched by both';

  @override
  String get matchFallback => 'Matched';

  @override
  String get howItWorksIntro =>
      'A notebook that stays on this device, and can answer questions about what you wrote.';

  @override
  String get howItWorksWritingTitle => 'Writing';

  @override
  String get howItWorksWritingBody =>
      'A note is a page. Write freely; it saves as you go, on this device.';

  @override
  String get howItWorksFindingTitle => 'Finding';

  @override
  String get howItWorksFindingBody =>
      'Search matches the words you type and the sense of what you wrote, at the same time. Each result says which one found it.';

  @override
  String get howItWorksAskingTitle => 'Asking';

  @override
  String get howItWorksAskingBody =>
      'Ask answers from your own notes and shows the passages it used. If your notes do not cover the question, it says so instead of guessing.';

  @override
  String get howItWorksTwoWaysTitle => 'Two ways to answer';

  @override
  String get howItWorksTwoWaysBody =>
      'Without an API key, an answer is extracted from your notes — text chosen from what you wrote. With a key, a model writes the answer, with the same sources shown. The key is optional.';

  @override
  String get howItWorksDataTitle => 'Your data';

  @override
  String get howItWorksDataBody =>
      'There is no account, and Synapse does not upload your notebook. With answer generation on and a key saved, your question and the selected passages go to Groq. Image text recognition uses Google ML Kit, which can send usage and performance data to Google.';

  @override
  String get howItWorksSeePrivacy => 'Where your notes and key are kept';

  @override
  String get howItWorksAddKey => 'Add an API key';

  @override
  String get editorItalic => 'Italic';

  @override
  String get editorCode => 'Code';

  @override
  String get editorImage => 'Image';

  @override
  String get editorTags => 'Tags';

  @override
  String notebookDeleteNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count notes?',
      one: 'Delete this note?',
    );
    return '$_temp0';
  }

  @override
  String notebookDeleteNoteBody(String title) {
    return '“$title” and its index entries will be removed. This cannot be undone.';
  }

  @override
  String notebookDeleteNotesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count notes and their index entries will be removed. This cannot be undone.',
      one: '1 note and its index entries will be removed. This cannot be undone.',
    );
    return '$_temp0';
  }

  @override
  String get designShare => 'Share';

  @override
  String get designThinking => 'Thinking…';

  @override
  String designCitedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cited notes',
      one: '1 cited note',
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
    return 'Image not available: $name';
  }

  @override
  String editorPaperTone(String name) {
    return '$name paper';
  }

  @override
  String settingsDemoLoaded(int notes, int passages) {
    String _temp0 = intl.Intl.pluralLogic(
      notes,
      locale: localeName,
      other: 'Loaded $notes sample notes',
      one: 'Loaded 1 sample note',
    );
    String _temp1 = intl.Intl.pluralLogic(
      passages,
      locale: localeName,
      other: 'indexed $passages passages',
      one: 'indexed 1 passage',
    );
    return '$_temp0 and $_temp1. Open the Ask tab.';
  }

  @override
  String settingsIndexedPassages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Indexed $count passages.',
      one: 'Indexed 1 passage.',
    );
    return '$_temp0';
  }

  @override
  String settingsIndexedRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passages remaining.',
      one: '1 passage remaining.',
    );
    return '$_temp0';
  }

  @override
  String settingsKeySavedModel(String model) {
    return 'Key saved. Answers will be written by $model.';
  }

  @override
  String askSavedDate(String date) {
    return 'Saved $date';
  }
}
