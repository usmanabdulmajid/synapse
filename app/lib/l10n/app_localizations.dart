import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_sw.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ar'),
    Locale('de'),
    Locale('es'),
    Locale('fr'),
    Locale('ja'),
    Locale('pt'),
    Locale('sw'),
    Locale('zh'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Synapse'**
  String get appName;

  /// No description provided for @navNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get navNotes;

  /// No description provided for @navAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get navAsk;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @titleNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get titleNotes;

  /// No description provided for @titleNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get titleNote;

  /// No description provided for @titleRelatedNotes.
  ///
  /// In en, this message translates to:
  /// **'Related notes'**
  String get titleRelatedNotes;

  /// No description provided for @titleNewNote.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get titleNewNote;

  /// No description provided for @titleAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get titleAsk;

  /// No description provided for @titleOtherRetrievedNotes.
  ///
  /// In en, this message translates to:
  /// **'Other Retrieved Notes'**
  String get titleOtherRetrievedNotes;

  /// No description provided for @titleSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get titleSettings;

  /// No description provided for @titleAnswerGeneration.
  ///
  /// In en, this message translates to:
  /// **'Answer generation'**
  String get titleAnswerGeneration;

  /// No description provided for @titleSearchIndexing.
  ///
  /// In en, this message translates to:
  /// **'Search & indexing'**
  String get titleSearchIndexing;

  /// No description provided for @titleNotebookData.
  ///
  /// In en, this message translates to:
  /// **'Notebook & data'**
  String get titleNotebookData;

  /// No description provided for @titlePrivacyStorage.
  ///
  /// In en, this message translates to:
  /// **'Privacy & storage'**
  String get titlePrivacyStorage;

  /// No description provided for @titleAdvancedDemo.
  ///
  /// In en, this message translates to:
  /// **'Advanced / Demo'**
  String get titleAdvancedDemo;

  /// No description provided for @actionRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get actionRetry;

  /// No description provided for @actionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get actionDelete;

  /// The app bar title while notes are selected.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String notesSelected(int count);

  /// No description provided for @askAddApiKey.
  ///
  /// In en, this message translates to:
  /// **'Add API key'**
  String get askAddApiKey;

  /// No description provided for @askAnswerGenerationInactive.
  ///
  /// In en, this message translates to:
  /// **'Answer generation is not active'**
  String get askAnswerGenerationInactive;

  /// No description provided for @askEnableAnswerGeneration.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get askEnableAnswerGeneration;

  /// No description provided for @askAskNotebook.
  ///
  /// In en, this message translates to:
  /// **'Ask your notebook'**
  String get askAskNotebook;

  /// No description provided for @askAskNotesQuestion.
  ///
  /// In en, this message translates to:
  /// **'Ask your notes a question'**
  String get askAskNotesQuestion;

  /// No description provided for @askBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get askBack;

  /// No description provided for @askNoOtherRetrievedNotes.
  ///
  /// In en, this message translates to:
  /// **'No other retrieved notes'**
  String get askNoOtherRetrievedNotes;

  /// No description provided for @askTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get askTryAgain;

  /// No description provided for @designAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get designAnswer;

  /// No description provided for @designOpenNote.
  ///
  /// In en, this message translates to:
  /// **'Open note'**
  String get designOpenNote;

  /// No description provided for @designSources.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get designSources;

  /// No description provided for @editorAttachedImage.
  ///
  /// In en, this message translates to:
  /// **'Attached image'**
  String get editorAttachedImage;

  /// No description provided for @editorCloseImage.
  ///
  /// In en, this message translates to:
  /// **'Close image'**
  String get editorCloseImage;

  /// No description provided for @editorCloseNote.
  ///
  /// In en, this message translates to:
  /// **'Close note'**
  String get editorCloseNote;

  /// No description provided for @editorDeleteNote.
  ///
  /// In en, this message translates to:
  /// **'Delete note'**
  String get editorDeleteNote;

  /// No description provided for @editorLoadingImage.
  ///
  /// In en, this message translates to:
  /// **'Loading image'**
  String get editorLoadingImage;

  /// No description provided for @editorMoreNoteActions.
  ///
  /// In en, this message translates to:
  /// **'More note actions'**
  String get editorMoreNoteActions;

  /// No description provided for @editorNoteBody.
  ///
  /// In en, this message translates to:
  /// **'Note body'**
  String get editorNoteBody;

  /// No description provided for @editorNoteNotFound.
  ///
  /// In en, this message translates to:
  /// **'Note not found'**
  String get editorNoteNotFound;

  /// No description provided for @editorNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Note title'**
  String get editorNoteTitle;

  /// No description provided for @editorOpenedAtCitedPassage.
  ///
  /// In en, this message translates to:
  /// **'Opened at the cited passage.'**
  String get editorOpenedAtCitedPassage;

  /// No description provided for @editorRemoveImage.
  ///
  /// In en, this message translates to:
  /// **'Remove image'**
  String get editorRemoveImage;

  /// No description provided for @editorSeeRelatedNotes.
  ///
  /// In en, this message translates to:
  /// **'See related notes'**
  String get editorSeeRelatedNotes;

  /// No description provided for @editorSomethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get editorSomethingWentWrong;

  /// No description provided for @editorTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get editorTitle;

  /// No description provided for @editorWriteNote.
  ///
  /// In en, this message translates to:
  /// **'Write a note…'**
  String get editorWriteNote;

  /// No description provided for @notebookBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get notebookBack;

  /// No description provided for @notebookCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get notebookCancel;

  /// No description provided for @notebookCloseTagPicker.
  ///
  /// In en, this message translates to:
  /// **'Close the tag picker'**
  String get notebookCloseTagPicker;

  /// No description provided for @notebookDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get notebookDelete;

  /// No description provided for @notebookTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get notebookTags;

  /// No description provided for @notesAllNotes.
  ///
  /// In en, this message translates to:
  /// **'All notes'**
  String get notesAllNotes;

  /// No description provided for @notesGot.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get notesGot;

  /// No description provided for @notesNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get notesNoMatches;

  /// No description provided for @notesNoNotesYet.
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get notesNoNotesYet;

  /// No description provided for @notesSomethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get notesSomethingWentWrong;

  /// No description provided for @settingsAdvancedDemo.
  ///
  /// In en, this message translates to:
  /// **'Advanced / Demo'**
  String get settingsAdvancedDemo;

  /// No description provided for @settingsAndroidIosKeyKeptPlatforms.
  ///
  /// In en, this message translates to:
  /// **'On Android and iOS, the key is kept in the platform\'s secure storage — the Keystore on Android and the Keychain on iOS.'**
  String get settingsAndroidIosKeyKeptPlatforms;

  /// No description provided for @settingsAnswerGeneration.
  ///
  /// In en, this message translates to:
  /// **'Answer generation'**
  String get settingsAnswerGeneration;

  /// No description provided for @settingsUseAnswerGeneration.
  ///
  /// In en, this message translates to:
  /// **'Use answer generation'**
  String get settingsUseAnswerGeneration;

  /// No description provided for @settingsAnswerGenerationOn.
  ///
  /// In en, this message translates to:
  /// **'On. Answers are written by a model with your saved key.'**
  String get settingsAnswerGenerationOn;

  /// No description provided for @settingsAnswerGenerationOnNoKey.
  ///
  /// In en, this message translates to:
  /// **'On. Save a key below to have a model write your answers.'**
  String get settingsAnswerGenerationOnNoKey;

  /// No description provided for @settingsAnswerGenerationOff.
  ///
  /// In en, this message translates to:
  /// **'Off. Answers are extracted from your notes, even when a key is saved.'**
  String get settingsAnswerGenerationOff;

  /// No description provided for @settingsAnswerGenerationOnePartCanUse.
  ///
  /// In en, this message translates to:
  /// **'Answer generation can use the network. Without a key, answers are extracted on this device. With a key saved and answer generation on, your question and the passages used to answer it are sent to Groq. Image text recognition uses Google ML Kit, which can send usage and performance data to Google.'**
  String get settingsAnswerGenerationOnePartCanUse;

  /// No description provided for @settingsApiKey.
  ///
  /// In en, this message translates to:
  /// **'API key'**
  String get settingsApiKey;

  /// No description provided for @settingsBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get settingsBack;

  /// No description provided for @settingsBackUpRestoreClearNotes.
  ///
  /// In en, this message translates to:
  /// **'Back up, restore, or clear your notes.'**
  String get settingsBackUpRestoreClearNotes;

  /// No description provided for @settingsBackupRestore.
  ///
  /// In en, this message translates to:
  /// **'Backup & restore'**
  String get settingsBackupRestore;

  /// No description provided for @settingsBrowserGaveNoPersistentStorageSo.
  ///
  /// In en, this message translates to:
  /// **'This browser gave no persistent storage, so notes will be lost when the tab closes.'**
  String get settingsBrowserGaveNoPersistentStorageSo;

  /// No description provided for @settingsCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get settingsCancel;

  /// No description provided for @settingsCheckingIndex.
  ///
  /// In en, this message translates to:
  /// **'Checking index…'**
  String get settingsCheckingIndex;

  /// No description provided for @settingsChooseFileImport.
  ///
  /// In en, this message translates to:
  /// **'Choose a file to import'**
  String get settingsChooseFileImport;

  /// No description provided for @settingsChooseHowRepliesAreWritten.
  ///
  /// In en, this message translates to:
  /// **'Choose how replies are written.'**
  String get settingsChooseHowRepliesAreWritten;

  /// No description provided for @settingsChooseHowSynapseLooks.
  ///
  /// In en, this message translates to:
  /// **'Choose how Synapse looks'**
  String get settingsChooseHowSynapseLooks;

  /// No description provided for @settingsClearAllNotes.
  ///
  /// In en, this message translates to:
  /// **'Clear all notes'**
  String get settingsClearAllNotes;

  /// No description provided for @settingsConfigureNotebook.
  ///
  /// In en, this message translates to:
  /// **'Configure your notebook.'**
  String get settingsConfigureNotebook;

  /// No description provided for @settingsDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsDark;

  /// No description provided for @settingsDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all'**
  String get settingsDeleteAll;

  /// No description provided for @settingsDeleteEveryNote.
  ///
  /// In en, this message translates to:
  /// **'Delete every note?'**
  String get settingsDeleteEveryNote;

  /// No description provided for @settingsDeleteEveryNoteDeviceCannotBe.
  ///
  /// In en, this message translates to:
  /// **'Delete every note on this device. Cannot be undone.'**
  String get settingsDeleteEveryNoteDeviceCannotBe;

  /// No description provided for @settingsDeletesEveryNoteDeviceReplacesThem.
  ///
  /// In en, this message translates to:
  /// **'This deletes every note on this device and replaces them with the sample notebook. It cannot be undone.'**
  String get settingsDeletesEveryNoteDeviceReplacesThem;

  /// No description provided for @settingsDeletesNotesHereLoadsSamplesInstead.
  ///
  /// In en, this message translates to:
  /// **'Deletes the notes here and loads the samples instead.'**
  String get settingsDeletesNotesHereLoadsSamplesInstead;

  /// No description provided for @settingsEmbedAnythingStillWaiting.
  ///
  /// In en, this message translates to:
  /// **'Embed anything still waiting.'**
  String get settingsEmbedAnythingStillWaiting;

  /// No description provided for @settingsEveryPassageIndexed.
  ///
  /// In en, this message translates to:
  /// **'Every passage is indexed'**
  String get settingsEveryPassageIndexed;

  /// No description provided for @settingsExportNotebook.
  ///
  /// In en, this message translates to:
  /// **'Export notebook'**
  String get settingsExportNotebook;

  /// No description provided for @settingsImportLastExportInstead.
  ///
  /// In en, this message translates to:
  /// **'Import the last export instead'**
  String get settingsImportLastExportInstead;

  /// No description provided for @settingsIndexNow.
  ///
  /// In en, this message translates to:
  /// **'Index now'**
  String get settingsIndexNow;

  /// No description provided for @settingsIndexStatus.
  ///
  /// In en, this message translates to:
  /// **'Index status'**
  String get settingsIndexStatus;

  /// No description provided for @settingsIndexStatusUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Index status unavailable'**
  String get settingsIndexStatusUnavailable;

  /// No description provided for @settingsIndexing.
  ///
  /// In en, this message translates to:
  /// **'Indexing'**
  String get settingsIndexing;

  /// No description provided for @settingsKeepEveryNoteSearchableByMeaning.
  ///
  /// In en, this message translates to:
  /// **'Keep every note ready for word-vector search.'**
  String get settingsKeepEveryNoteSearchableByMeaning;

  /// No description provided for @settingsKeyKeptDevicesSecureStorage.
  ///
  /// In en, this message translates to:
  /// **'On Android and iOS, the key is kept in this device\'s secure storage. On the web, it is kept in session storage and is readable by anything running on that page. It is removed when the tab closes.'**
  String get settingsKeyKeptDevicesSecureStorage;

  /// No description provided for @settingsKeySentOnlyProviderChooseSaving.
  ///
  /// In en, this message translates to:
  /// **'The key is sent only to Groq. Saving an empty key removes it from this device.'**
  String get settingsKeySentOnlyProviderChooseSaving;

  /// No description provided for @settingsLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsLight;

  /// No description provided for @settingsLoadSampleNotes.
  ///
  /// In en, this message translates to:
  /// **'Load sample notes'**
  String get settingsLoadSampleNotes;

  /// No description provided for @settingsManageNotes.
  ///
  /// In en, this message translates to:
  /// **'Manage notes'**
  String get settingsManageNotes;

  /// No description provided for @settingsNewNotesAreSearchableByKeyword.
  ///
  /// In en, this message translates to:
  /// **'New notes are searchable by keyword immediately. Indexing adds a word-vector ranking that compares shared words. It does not understand meaning.'**
  String get settingsNewNotesAreSearchableByKeyword;

  /// No description provided for @settingsNotebookCanLeaveAsOneFile.
  ///
  /// In en, this message translates to:
  /// **'Your notebook can leave as one file and come back the same way. Everything here stays on this device.'**
  String get settingsNotebookCanLeaveAsOneFile;

  /// No description provided for @settingsNotebookData.
  ///
  /// In en, this message translates to:
  /// **'Notebook & data'**
  String get settingsNotebookData;

  /// No description provided for @settingsNotesAlreadyExistDiffer.
  ///
  /// In en, this message translates to:
  /// **'Notes that already exist and differ'**
  String get settingsNotesAlreadyExistDiffer;

  /// No description provided for @settingsOnePlainTextFileEveryNote.
  ///
  /// In en, this message translates to:
  /// **'One plain-text file of every note. Images are named, not included.'**
  String get settingsOnePlainTextFileEveryNote;

  /// No description provided for @settingsOpensDevicesOwnFileChooser.
  ///
  /// In en, this message translates to:
  /// **'Opens this device\'s own file chooser.'**
  String get settingsOpensDevicesOwnFileChooser;

  /// No description provided for @settingsPrivacyStorage.
  ///
  /// In en, this message translates to:
  /// **'Privacy & storage'**
  String get settingsPrivacyStorage;

  /// No description provided for @settingsReadFileSynapseSavedMostRecently.
  ///
  /// In en, this message translates to:
  /// **'Read the file Synapse saved most recently.'**
  String get settingsReadFileSynapseSavedMostRecently;

  /// No description provided for @settingsReadingNotes.
  ///
  /// In en, this message translates to:
  /// **'Reading your notes…'**
  String get settingsReadingNotes;

  /// No description provided for @settingsReadyMadeNotebookTryingApp.
  ///
  /// In en, this message translates to:
  /// **'A ready-made notebook for trying the app.'**
  String get settingsReadyMadeNotebookTryingApp;

  /// No description provided for @settingsRemovesAllNotesFromDeviceIncluding.
  ///
  /// In en, this message translates to:
  /// **'This removes all notes from this device, including any sample notes. It cannot be undone.'**
  String get settingsRemovesAllNotesFromDeviceIncluding;

  /// No description provided for @settingsReplaceNotebook.
  ///
  /// In en, this message translates to:
  /// **'Replace your notebook?'**
  String get settingsReplaceNotebook;

  /// No description provided for @settingsReplaceNotes.
  ///
  /// In en, this message translates to:
  /// **'Replace notes'**
  String get settingsReplaceNotes;

  /// No description provided for @settingsReplaceSampleNotes.
  ///
  /// In en, this message translates to:
  /// **'Replace with sample notes'**
  String get settingsReplaceSampleNotes;

  /// No description provided for @settingsSampleNotes.
  ///
  /// In en, this message translates to:
  /// **'Sample notes'**
  String get settingsSampleNotes;

  /// No description provided for @settingsSampleNotesTestingTools.
  ///
  /// In en, this message translates to:
  /// **'Sample notes and testing tools.'**
  String get settingsSampleNotesTestingTools;

  /// No description provided for @settingsSaveKey.
  ///
  /// In en, this message translates to:
  /// **'Save key'**
  String get settingsSaveKey;

  /// No description provided for @settingsSearchIndexing.
  ///
  /// In en, this message translates to:
  /// **'Search & indexing'**
  String get settingsSearchIndexing;

  /// No description provided for @settingsSearchMatchesWordsMeaning.
  ///
  /// In en, this message translates to:
  /// **'Search combines keyword and word-vector rankings.'**
  String get settingsSearchMatchesWordsMeaning;

  /// No description provided for @settingsStoredDeviceOnlyNeverSentAnywhere.
  ///
  /// In en, this message translates to:
  /// **'Stored on this device only. Sent only to Groq when you ask a question.'**
  String get settingsStoredDeviceOnlyNeverSentAnywhere;

  /// No description provided for @settingsSynapseAnswersFromNotesNoKey.
  ///
  /// In en, this message translates to:
  /// **'Synapse answers from your notes with no key at all: the reply is extracted on this device. A key lets a model write the reply instead — still built only from your notes, and still cited.'**
  String get settingsSynapseAnswersFromNotesNoKey;

  /// No description provided for @settingsSynapseLocalFirstNotebookKeptDevice.
  ///
  /// In en, this message translates to:
  /// **'Synapse works locally first. Your notebook is kept on this device. There is no Synapse account, and Synapse does not upload your notebook.'**
  String get settingsSynapseLocalFirstNotebookKeptDevice;

  /// No description provided for @settingsSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsSystem;

  /// No description provided for @settingsTheyAreAlreadySearchableByKeyword.
  ///
  /// In en, this message translates to:
  /// **'They are already searchable by keyword.'**
  String get settingsTheyAreAlreadySearchableByKeyword;

  /// No description provided for @settingsToolsTestingDemonstrationsTheseActionsChange.
  ///
  /// In en, this message translates to:
  /// **'Tools for testing and demonstrations. These actions change the notebook on this device.'**
  String get settingsToolsTestingDemonstrationsTheseActionsChange;

  /// No description provided for @settingsVersionImportedOneDiffer.
  ///
  /// In en, this message translates to:
  /// **'Your version and the imported one differ.'**
  String get settingsVersionImportedOneDiffer;

  /// No description provided for @settingsWebThereNoSecureStorageAvailable.
  ///
  /// In en, this message translates to:
  /// **'On the web, there is no secure storage available to a page. The key is kept in session storage and is readable by anything running on that page. It is removed when the tab closes. Use a restricted key, or no key, on the web.'**
  String get settingsWebThereNoSecureStorageAvailable;

  /// No description provided for @settingsWhereApiKeyLives.
  ///
  /// In en, this message translates to:
  /// **'Where your API key lives'**
  String get settingsWhereApiKeyLives;

  /// No description provided for @settingsWhereNotesKeyAreKept.
  ///
  /// In en, this message translates to:
  /// **'Where your notes and key are kept.'**
  String get settingsWhereNotesKeyAreKept;

  /// No description provided for @settingsWhereNotesLive.
  ///
  /// In en, this message translates to:
  /// **'Where your notes live'**
  String get settingsWhereNotesLive;

  /// No description provided for @shellCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get shellCancel;

  /// No description provided for @shellDeleteSelectedNotes.
  ///
  /// In en, this message translates to:
  /// **'Delete selected notes'**
  String get shellDeleteSelectedNotes;

  /// No description provided for @askEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Answers are based solely on your notes, with links to the passages an answer used. If your notes do not contain enough information to answer a question, you will be told instead of given a guess.'**
  String get askEmptyBody;

  /// No description provided for @notesSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search your notes'**
  String get notesSearchLabel;

  /// No description provided for @notebookTagPickerLabel.
  ///
  /// In en, this message translates to:
  /// **'Search or create a tag'**
  String get notebookTagPickerLabel;

  /// No description provided for @notebookTagPickerHint.
  ///
  /// In en, this message translates to:
  /// **'Search or create a tag…'**
  String get notebookTagPickerHint;

  /// No description provided for @designUngrounded.
  ///
  /// In en, this message translates to:
  /// **'Your notes do not answer this. Nothing was generated, because the answer would not have come from them.'**
  String get designUngrounded;

  /// No description provided for @designUncited.
  ///
  /// In en, this message translates to:
  /// **'No notes were cited by this answer.'**
  String get designUncited;

  /// No description provided for @designGroundedCaption.
  ///
  /// In en, this message translates to:
  /// **'Based on information in your notes.'**
  String get designGroundedCaption;

  /// No description provided for @editorNoteNotFoundBody.
  ///
  /// In en, this message translates to:
  /// **'This note is not in your notebook. It may have been deleted, or the link may be out of date.'**
  String get editorNoteNotFoundBody;

  /// No description provided for @notebookSaveFailedBody.
  ///
  /// In en, this message translates to:
  /// **'A note could not be saved, so your last edit is only on the note itself. Open it and try again.'**
  String get notebookSaveFailedBody;

  /// No description provided for @notebookNoTagsYet.
  ///
  /// In en, this message translates to:
  /// **'No tags on this note yet. Type a name above to add one.'**
  String get notebookNoTagsYet;

  /// No description provided for @notesSearchEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Type a word or a phrase. Results are ranked by relevance and open the note they came from.'**
  String get notesSearchEmptyBody;

  /// No description provided for @notesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Write your first note. It stays on this device and is indexed here, so you can search it by keyword or by word-vector similarity, and ask questions about it with links to the passages an answer used.'**
  String get notesEmptyBody;

  /// No description provided for @settingsDemoAddsSamples.
  ///
  /// In en, this message translates to:
  /// **'Adds the samples to an empty notebook.'**
  String get settingsDemoAddsSamples;

  /// No description provided for @notebookNoRelatedYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing else in your notebook is close to this note yet.'**
  String get notebookNoRelatedYet;

  /// No description provided for @notebookLookingForRelated.
  ///
  /// In en, this message translates to:
  /// **'Looking for related notes…'**
  String get notebookLookingForRelated;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get errorGeneric;

  /// No description provided for @errorStorage.
  ///
  /// In en, this message translates to:
  /// **'Could not read your notes. Restart the app.'**
  String get errorStorage;

  /// No description provided for @errorNoteNotFound.
  ///
  /// In en, this message translates to:
  /// **'That note is not in your notebook.'**
  String get errorNoteNotFound;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'You appear to be offline.'**
  String get errorNetwork;

  /// No description provided for @errorInvalidKey.
  ///
  /// In en, this message translates to:
  /// **'That API key was rejected. Check it and retry.'**
  String get errorInvalidKey;

  /// No description provided for @errorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Rate limited by the provider. Try again shortly.'**
  String get errorRateLimited;

  /// No description provided for @errorProvider.
  ///
  /// In en, this message translates to:
  /// **'The model provider returned an unusable reply.'**
  String get errorProvider;

  /// No description provided for @errorEmbeddingMismatch.
  ///
  /// In en, this message translates to:
  /// **'Re-indexing your notes for a new embedder.'**
  String get errorEmbeddingMismatch;

  /// No description provided for @errorDemoConflict.
  ///
  /// In en, this message translates to:
  /// **'The sample notes could not be added.'**
  String get errorDemoConflict;

  /// No description provided for @errorImagePickCancelled.
  ///
  /// In en, this message translates to:
  /// **'No image was chosen.'**
  String get errorImagePickCancelled;

  /// No description provided for @errorUnreadableAttachment.
  ///
  /// In en, this message translates to:
  /// **'That image could not be read.'**
  String get errorUnreadableAttachment;

  /// No description provided for @errorAttachmentTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That image is too large to attach.'**
  String get errorAttachmentTooLarge;

  /// No description provided for @errorPhotoPermission.
  ///
  /// In en, this message translates to:
  /// **'Synapse could not open your photos. Allow access in Settings and try again.'**
  String get errorPhotoPermission;

  /// No description provided for @errorTextRecognition.
  ///
  /// In en, this message translates to:
  /// **'Text could not be read from that image.'**
  String get errorTextRecognition;

  /// No description provided for @errorNotebookTransfer.
  ///
  /// In en, this message translates to:
  /// **'That notebook file could not be read.'**
  String get errorNotebookTransfer;

  /// No description provided for @errorExportFailed.
  ///
  /// In en, this message translates to:
  /// **'The export failed.'**
  String get errorExportFailed;

  /// No description provided for @errorImportFailed.
  ///
  /// In en, this message translates to:
  /// **'The import failed.'**
  String get errorImportFailed;

  /// No description provided for @errorExportUnreadable.
  ///
  /// In en, this message translates to:
  /// **'That file could not be read.'**
  String get errorExportUnreadable;

  /// No description provided for @errorClearNotes.
  ///
  /// In en, this message translates to:
  /// **'Could not clear the notes.'**
  String get errorClearNotes;

  /// No description provided for @errorLoadSamples.
  ///
  /// In en, this message translates to:
  /// **'Could not load the samples.'**
  String get errorLoadSamples;

  /// No description provided for @errorIndexingFailed.
  ///
  /// In en, this message translates to:
  /// **'Indexing failed.'**
  String get errorIndexingFailed;

  /// No description provided for @errorTagsUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Your tags could not be read.'**
  String get errorTagsUnreadable;

  /// Shown after the sample notebook is seeded. {count} is the number of notes.
  ///
  /// In en, this message translates to:
  /// **'Loaded {count} sample notes so there is something to search. They are ordinary notes — edit or delete them freely, or clear them from Settings.'**
  String notesSampleLoaded(int count);

  /// The indexing backlog notice on the notes list.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 passage still to be indexed. It is searchable by keyword now.} other{{count} passages still to be indexed. They are searchable by keyword now.}}'**
  String notesPendingIndex(int count);

  /// The empty search result. {query} is what the reader typed.
  ///
  /// In en, this message translates to:
  /// **'Nothing in your notes matches “{query}”. Try different words, or a phrase you remember writing.'**
  String notesNoMatchesBody(String query);

  /// A tag scope chip. The # is the tag marker and is not translated.
  ///
  /// In en, this message translates to:
  /// **'#{name}'**
  String notesTagScopeLabel(String name);

  /// The metadata row's tag count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 tag} other{{count} tags}}'**
  String editorTagCount(int count);

  /// The indexing row on the search and indexing page.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 passage still to index} other{{count} passages still to index}}'**
  String settingsPendingIndexTitle(int count);

  /// The last row of the tag picker when the typed name is not a tag yet.
  ///
  /// In en, this message translates to:
  /// **'Create #{name}'**
  String notebookCreateTag(String name);

  /// The remove action on an attached tag.
  ///
  /// In en, this message translates to:
  /// **'Remove #{name}'**
  String notebookRemoveTag(String name);

  /// Confirmation after clearing the notebook.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Deleted 1 note.} other{Deleted {count} notes.}}'**
  String settingsDeletedNotes(int count);

  /// No description provided for @editorImageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Image not available'**
  String get editorImageUnavailable;

  /// No description provided for @editorImageUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The image could not be read.'**
  String get editorImageUnreadable;

  /// No description provided for @editorImageNotShown.
  ///
  /// In en, this message translates to:
  /// **'Image not available: this image could not be shown.'**
  String get editorImageNotShown;

  /// Named with the model and the endpoint, so the reader sees what will be contacted.
  ///
  /// In en, this message translates to:
  /// **'With a key saved, replies are written by {model} via {baseUrl}.'**
  String settingsReplyModel(String model, String baseUrl);

  /// No description provided for @designCitationLabel.
  ///
  /// In en, this message translates to:
  /// **'Citation {marker}'**
  String designCitationLabel(int marker);

  /// Stands in for a file name when the platform did not give one.
  ///
  /// In en, this message translates to:
  /// **'This file'**
  String get settingsThisFile;

  /// The first line of an import preview: which file, and what it would change.
  ///
  /// In en, this message translates to:
  /// **'{fileName}: {summary}'**
  String settingsPlanLine(String fileName, String summary);

  /// No description provided for @settingsReplaceConflict.
  ///
  /// In en, this message translates to:
  /// **'Replace “{title}” with the imported version'**
  String settingsReplaceConflict(String title);

  /// No description provided for @settingsImagesNamed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This file names 1 image and does not include it.} other{This file names {count} images and does not include them.}}'**
  String settingsImagesNamed(int count);

  /// No description provided for @settingsUnchangedNotes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 note is already the same and is left alone.} other{{count} notes are already the same and are left alone.}}'**
  String settingsUnchangedNotes(int count);

  /// No description provided for @settingsImportCount.
  ///
  /// In en, this message translates to:
  /// **'Import {count, plural, =1{1 note} other{{count} notes}}'**
  String settingsImportCount(int count);

  /// No description provided for @settingsWouldExport.
  ///
  /// In en, this message translates to:
  /// **'This would export {count, plural, =1{1 note} other{{count} notes}}.'**
  String settingsWouldExport(int count);

  /// No description provided for @settingsPlanAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 new note would be added.} other{{count} new notes would be added.}}'**
  String settingsPlanAdded(int count);

  /// No description provided for @settingsPlanUnchanged.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 note is already the same.} other{{count} notes are already the same.}}'**
  String settingsPlanUnchanged(int count);

  /// No description provided for @settingsPlanConflicts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 note exists and differs — choose below.} other{{count} notes exist and differ — choose below.}}'**
  String settingsPlanConflicts(int count);

  /// No description provided for @settingsPlanNoNotes.
  ///
  /// In en, this message translates to:
  /// **'This file holds no notes.'**
  String get settingsPlanNoNotes;

  /// No description provided for @settingsMissingFields.
  ///
  /// In en, this message translates to:
  /// **'This file does not carry: {fields}.'**
  String settingsMissingFields(String fields);

  /// No description provided for @settingsExportedAs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Exported 1 note as {fileName}.} other{Exported {count} notes as {fileName}.}}'**
  String settingsExportedAs(int count, String fileName);

  /// No description provided for @settingsExportedImagesOmitted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 image is named in it but not included.} other{{count} images are named in it but not included.}}'**
  String settingsExportedImagesOmitted(int count);

  /// No description provided for @settingsImportedNotes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 note.} other{Imported {count} notes.}}'**
  String settingsImportedNotes(int count);

  /// No description provided for @settingsReplacedNotes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Replaced 1 note.} other{Replaced {count} notes.}}'**
  String settingsReplacedNotes(int count);

  /// No description provided for @settingsNothingWritten.
  ///
  /// In en, this message translates to:
  /// **'Nothing was written.'**
  String get settingsNothingWritten;

  /// No description provided for @settingsConflictsKept.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 conflicting note was left as it is.} other{{count} conflicting notes were left as they are.}}'**
  String settingsConflictsKept(int count);

  /// No description provided for @settingsImagesOmitted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 image in this file was not included.} other{{count} images in this file were not included.}}'**
  String settingsImagesOmitted(int count);

  /// Used when a note has no title and no first line to stand in for one.
  ///
  /// In en, this message translates to:
  /// **'Untitled note'**
  String get editorUntitledNote;

  /// The Settings page that picks the app language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get titleLanguage;

  /// The Settings row that opens the language picker.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// The language row's one-line description.
  ///
  /// In en, this message translates to:
  /// **'The language Synapse speaks.'**
  String get settingsLanguageSubtitle;

  /// The first row of the picker, which defers to the phone. {language} is the endonym of the language the device currently resolves to.
  ///
  /// In en, this message translates to:
  /// **'Following your device: {language}'**
  String languageSystemSubtitle(String language);

  /// The paragraph under the language list. {count} is the number of languages the build supports.
  ///
  /// In en, this message translates to:
  /// **'Synapse is available in {count} languages. The interface, and the formatting of numbers and dates, follow the language you choose.'**
  String languageExplanation(int count);

  /// No description provided for @askAskQuestionSeePassagesBehindIts.
  ///
  /// In en, this message translates to:
  /// **'Ask a question to see the passages behind its answer.'**
  String get askAskQuestionSeePassagesBehindIts;

  /// No description provided for @askNoteUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Note unavailable'**
  String get askNoteUnavailable;

  /// No description provided for @askThereNoOtherRetrievedPassagesAnswer.
  ///
  /// In en, this message translates to:
  /// **'There are no other retrieved passages for this answer.'**
  String get askThereNoOtherRetrievedPassagesAnswer;

  /// No description provided for @designAddNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get designAddNote;

  /// No description provided for @designCited.
  ///
  /// In en, this message translates to:
  /// **'Not cited'**
  String get designCited;

  /// No description provided for @designCitedNote.
  ///
  /// In en, this message translates to:
  /// **'Cited note'**
  String get designCitedNote;

  /// No description provided for @designDeselectNote.
  ///
  /// In en, this message translates to:
  /// **'Deselect note'**
  String get designDeselectNote;

  /// No description provided for @designNewNote.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get designNewNote;

  /// No description provided for @designRetrievedNote.
  ///
  /// In en, this message translates to:
  /// **'Retrieved note'**
  String get designRetrievedNote;

  /// No description provided for @designSelectNote.
  ///
  /// In en, this message translates to:
  /// **'Select note'**
  String get designSelectNote;

  /// No description provided for @editorBulletedList.
  ///
  /// In en, this message translates to:
  /// **'Bulleted list'**
  String get editorBulletedList;

  /// No description provided for @editorEditNote.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get editorEditNote;

  /// No description provided for @editorEditingToolbar.
  ///
  /// In en, this message translates to:
  /// **'Editing toolbar'**
  String get editorEditingToolbar;

  /// No description provided for @editorNoteCouldSavedTextStillHere.
  ///
  /// In en, this message translates to:
  /// **'Your note could not be saved. Your text is still here — try again.'**
  String get editorNoteCouldSavedTextStillHere;

  /// No description provided for @editorNumberedList.
  ///
  /// In en, this message translates to:
  /// **'Numbered list'**
  String get editorNumberedList;

  /// No description provided for @editorPaperColour.
  ///
  /// In en, this message translates to:
  /// **'Paper colour'**
  String get editorPaperColour;

  /// No description provided for @editorReadNote.
  ///
  /// In en, this message translates to:
  /// **'Read note'**
  String get editorReadNote;

  /// No description provided for @editorSavedNotebook.
  ///
  /// In en, this message translates to:
  /// **'Saved to your notebook.'**
  String get editorSavedNotebook;

  /// No description provided for @notebookDeleteNote.
  ///
  /// In en, this message translates to:
  /// **'Delete this note?'**
  String get notebookDeleteNote;

  /// No description provided for @notebookNearlySameNote.
  ///
  /// In en, this message translates to:
  /// **'Nearly the same as this note'**
  String get notebookNearlySameNote;

  /// No description provided for @notesCloseSearch.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get notesCloseSearch;

  /// No description provided for @notesDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete that note. Your note is still here.'**
  String get notesDeleteFailed;

  /// No description provided for @notesDeselectNote.
  ///
  /// In en, this message translates to:
  /// **'Deselect note'**
  String get notesDeselectNote;

  /// No description provided for @notesSelectNote.
  ///
  /// In en, this message translates to:
  /// **'Select note'**
  String get notesSelectNote;

  /// No description provided for @settingsAskingDeviceFile.
  ///
  /// In en, this message translates to:
  /// **'Asking this device for a file…'**
  String get settingsAskingDeviceFile;

  /// What the app does with notes on a device, where storage is local.
  ///
  /// In en, this message translates to:
  /// **'On this device. Writing, reading and searching your notes work without a network. Your notes are not uploaded.'**
  String get settingsDeviceWritingReadingSearchingNotes;

  /// No description provided for @settingsHideKey.
  ///
  /// In en, this message translates to:
  /// **'Hide key'**
  String get settingsHideKey;

  /// No description provided for @settingsKeyRemovedAnswersWillExtractedFrom.
  ///
  /// In en, this message translates to:
  /// **'Key removed. Answers will be extracted from your notes.'**
  String get settingsKeyRemovedAnswersWillExtractedFrom;

  /// No description provided for @settingsKeySavedDevice.
  ///
  /// In en, this message translates to:
  /// **'A key is saved on this device.'**
  String get settingsKeySavedDevice;

  /// No description provided for @settingsNoKeySavedAnswersExtractedFrom.
  ///
  /// In en, this message translates to:
  /// **'No key saved. Answers are extracted from your notes.'**
  String get settingsNoKeySavedAnswersExtractedFrom;

  /// No description provided for @settingsNothingWaitingIndexed.
  ///
  /// In en, this message translates to:
  /// **'Nothing was waiting to be indexed.'**
  String get settingsNothingWaitingIndexed;

  /// No description provided for @settingsReadingLastExportSynapseSaved.
  ///
  /// In en, this message translates to:
  /// **'Reading the last export Synapse saved…'**
  String get settingsReadingLastExportSynapseSaved;

  /// No description provided for @settingsShowKey.
  ///
  /// In en, this message translates to:
  /// **'Show key'**
  String get settingsShowKey;

  /// Semantics for an answer that cites passages the notes do not contain. {markers} is the list of citation markers, already bracketed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Part of this answer cites a passage {markers} that was never in the notes searched. Treat those claims as unsupported.} other{Part of this answer cites passages {markers} that were never in the notes searched. Treat those claims as unsupported.}}'**
  String designUngroundedBody(int count, String markers);

  /// No description provided for @designViewOtherNotes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{View 1 other retrieved note} other{View {count} other retrieved notes}}'**
  String designViewOtherNotes(int count);

  /// No description provided for @askAnswerIncompleteBody.
  ///
  /// In en, this message translates to:
  /// **'The answer did not finish, so there are no retrieved passages to show.'**
  String get askAnswerIncompleteBody;

  /// No description provided for @askAllPassagesInSourcesBody.
  ///
  /// In en, this message translates to:
  /// **'All the retrieved passages used for this answer are already shown in Sources.'**
  String get askAllPassagesInSourcesBody;

  /// The storage note on the privacy page, naming the browser storage mode the web build is using.
  ///
  /// In en, this message translates to:
  /// **'On this device, using the browser’s “{mode}” storage.'**
  String settingsBrowserStorageBody(String mode);

  /// No description provided for @settingsNothingUploadedBody.
  ///
  /// In en, this message translates to:
  /// **'Your notes are not uploaded.'**
  String get settingsNothingUploadedBody;

  /// No description provided for @editorBold.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get editorBold;

  /// No description provided for @editorHeading.
  ///
  /// In en, this message translates to:
  /// **'Heading'**
  String get editorHeading;

  /// No description provided for @editorChecklist.
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get editorChecklist;

  /// No description provided for @designUncitedBody.
  ///
  /// In en, this message translates to:
  /// **'This answer cites no passage, so it cannot be traced back to a note.'**
  String get designUncitedBody;

  /// The heading above the theme switcher on the Settings overview.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// The Settings page that explains the app. Also the browser tab title for it.
  ///
  /// In en, this message translates to:
  /// **'How Synapse works'**
  String get titleHowItWorks;

  /// The Settings overview row that opens the explanation.
  ///
  /// In en, this message translates to:
  /// **'How Synapse works'**
  String get settingsHowItWorks;

  /// The one-line description under that row.
  ///
  /// In en, this message translates to:
  /// **'Writing, finding and asking, in one page.'**
  String get settingsHowItWorksSubtitle;

  /// The first row of the language picker: use whatever the phone is set to. The endonyms beside it are never translated.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get languageSystemDefault;

  /// The send control's tooltip while an answer is streaming.
  ///
  /// In en, this message translates to:
  /// **'Answering'**
  String get askAnswering;

  /// The send control's tooltip when nothing is streaming.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get askSubmit;

  /// The Ask screen's line naming how the answer was written, when an API key is set.
  ///
  /// In en, this message translates to:
  /// **'Generated with your API key'**
  String get askGeneratedWithKey;

  /// The Ask screen's line naming how the answer was written, with no key.
  ///
  /// In en, this message translates to:
  /// **'Extracted from your notes'**
  String get askExtractedFromNotes;

  /// The caption above the notes list's count.
  ///
  /// In en, this message translates to:
  /// **'Your library'**
  String get notesLibraryTitle;

  /// The number of notes in the library.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 note} other{{count} notes}}'**
  String notesLibraryCount(int count);

  /// The search control's name and tooltip when search is closed.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get notesSearchAction;

  /// A search result found by keyword (FTS5).
  ///
  /// In en, this message translates to:
  /// **'Matched by keywords'**
  String get matchByKeywords;

  /// A search result found by vector similarity.
  ///
  /// In en, this message translates to:
  /// **'Matched by word vectors'**
  String get matchByMeaning;

  /// A search result found by both halves of the hybrid search.
  ///
  /// In en, this message translates to:
  /// **'Matched by both'**
  String get matchByBoth;

  /// A result whose match reason this build does not have a sentence for.
  ///
  /// In en, this message translates to:
  /// **'Matched'**
  String get matchFallback;

  /// The first paragraph of the How Synapse works page.
  ///
  /// In en, this message translates to:
  /// **'A notebook that stays on this device, and can answer questions about what you wrote.'**
  String get howItWorksIntro;

  /// A section heading on the How Synapse works page.
  ///
  /// In en, this message translates to:
  /// **'Writing'**
  String get howItWorksWritingTitle;

  /// What writing a note does.
  ///
  /// In en, this message translates to:
  /// **'A note is a page. Write freely; it saves as you go, on this device.'**
  String get howItWorksWritingBody;

  /// A section heading on the How Synapse works page.
  ///
  /// In en, this message translates to:
  /// **'Finding'**
  String get howItWorksFindingTitle;

  /// How search works.
  ///
  /// In en, this message translates to:
  /// **'Search matches the words you type and the sense of what you wrote, at the same time. Each result says which one found it.'**
  String get howItWorksFindingBody;

  /// A section heading on the How Synapse works page.
  ///
  /// In en, this message translates to:
  /// **'Asking'**
  String get howItWorksAskingTitle;

  /// How asking works.
  ///
  /// In en, this message translates to:
  /// **'Ask answers from your own notes and shows the passages it used. If your notes do not cover the question, it says so instead of guessing.'**
  String get howItWorksAskingBody;

  /// A section heading on the How Synapse works page.
  ///
  /// In en, this message translates to:
  /// **'Two ways to answer'**
  String get howItWorksTwoWaysTitle;

  /// The difference between an extracted answer and a generated one.
  ///
  /// In en, this message translates to:
  /// **'Without an API key, an answer is extracted from your notes — text chosen from what you wrote. With a key, a model writes the answer, with the same sources shown. The key is optional.'**
  String get howItWorksTwoWaysBody;

  /// A section heading on the How Synapse works page.
  ///
  /// In en, this message translates to:
  /// **'Your data'**
  String get howItWorksDataTitle;

  /// What leaves the device, and when.
  ///
  /// In en, this message translates to:
  /// **'There is no account, and Synapse does not upload your notebook. With answer generation on and a key saved, your question and the selected passages go to Groq. Image text recognition uses Google ML Kit, which can send usage and performance data to Google.'**
  String get howItWorksDataBody;

  /// The link from How it works to the privacy page.
  ///
  /// In en, this message translates to:
  /// **'Where your notes and key are kept'**
  String get howItWorksSeePrivacy;

  /// The action offered when no API key is set.
  ///
  /// In en, this message translates to:
  /// **'Add an API key'**
  String get howItWorksAddKey;

  /// No description provided for @editorItalic.
  ///
  /// In en, this message translates to:
  /// **'Italic'**
  String get editorItalic;

  /// No description provided for @editorCode.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get editorCode;

  /// No description provided for @editorImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get editorImage;

  /// No description provided for @editorTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get editorTags;

  /// No description provided for @notebookDeleteNotes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete this note?} other{Delete {count} notes?}}'**
  String notebookDeleteNotes(int count);

  /// No description provided for @notebookDeleteNoteBody.
  ///
  /// In en, this message translates to:
  /// **'“{title}” and its index entries will be removed. This cannot be undone.'**
  String notebookDeleteNoteBody(String title);

  /// No description provided for @notebookDeleteNotesBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 note and its index entries will be removed. This cannot be undone.} other{{count} notes and their index entries will be removed. This cannot be undone.}}'**
  String notebookDeleteNotesBody(int count);

  /// No description provided for @designShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get designShare;

  /// No description provided for @designThinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking…'**
  String get designThinking;

  /// No description provided for @designCitedNotes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 cited note} other{{count} cited notes}}'**
  String designCitedNotes(int count);

  /// No description provided for @designCitedPassages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 passage} other{{count} passages}}'**
  String designCitedPassages(int count);

  /// No description provided for @designImageNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Image not available: {name}'**
  String designImageNotAvailable(String name);

  /// No description provided for @editorPaperTone.
  ///
  /// In en, this message translates to:
  /// **'{name} paper'**
  String editorPaperTone(String name);

  /// No description provided for @settingsDemoLoaded.
  ///
  /// In en, this message translates to:
  /// **'{notes, plural, =1{Loaded 1 sample note} other{Loaded {notes} sample notes}} and {passages, plural, =1{indexed 1 passage} other{indexed {passages} passages}}. Open the Ask tab.'**
  String settingsDemoLoaded(int notes, int passages);

  /// No description provided for @settingsIndexedPassages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Indexed 1 passage.} other{Indexed {count} passages.}}'**
  String settingsIndexedPassages(int count);

  /// No description provided for @settingsIndexedRemaining.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 passage remaining.} other{{count} passages remaining.}}'**
  String settingsIndexedRemaining(int count);

  /// No description provided for @settingsKeySavedModel.
  ///
  /// In en, this message translates to:
  /// **'Key saved. Answers will be written by {model}.'**
  String settingsKeySavedModel(String model);

  /// No description provided for @askSavedDate.
  ///
  /// In en, this message translates to:
  /// **'Saved {date}'**
  String askSavedDate(String date);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'ar',
    'de',
    'en',
    'es',
    'fr',
    'ja',
    'pt',
    'sw',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'ja':
      return AppLocalizationsJa();
    case 'pt':
      return AppLocalizationsPt();
    case 'sw':
      return AppLocalizationsSw();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
