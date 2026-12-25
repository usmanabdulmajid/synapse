// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Swahili (`sw`).
class AppLocalizationsSw extends AppLocalizations {
  AppLocalizationsSw([String locale = 'sw']) : super(locale);

  @override
  String get appName => 'Synapse';

  @override
  String get navNotes => 'Madokezo';

  @override
  String get navAsk => 'Uliza';

  @override
  String get navSettings => 'Mipangilio';

  @override
  String get titleNotes => 'Madokezo';

  @override
  String get titleNote => 'Dokezo';

  @override
  String get titleRelatedNotes => 'Madokezo yanayohusiana';

  @override
  String get titleNewNote => 'Dokezo jipya';

  @override
  String get titleAsk => 'Uliza';

  @override
  String get titleOtherRetrievedNotes => 'Madokezo mengine yaliyopatikana';

  @override
  String get titleSettings => 'Mipangilio';

  @override
  String get titleAnswerGeneration => 'Uzalishaji wa majibu';

  @override
  String get titleSearchIndexing => 'Utafutaji na uwekaji faharasa';

  @override
  String get titleNotebookData => 'Daftari na data';

  @override
  String get titlePrivacyStorage => 'Faragha na hifadhi';

  @override
  String get titleAdvancedDemo => 'Ya kina / Demo';

  @override
  String get actionRetry => 'Jaribu tena';

  @override
  String get actionDelete => 'Futa';

  @override
  String notesSelected(int count) {
    return 'Imechaguliwa: $count';
  }

  @override
  String get askAddApiKey => 'Ongeza ufunguo wa API';

  @override
  String get askAnswerGenerationInactive =>
      'Utengenezaji wa majibu haujawezeshwa';

  @override
  String get askEnableAnswerGeneration => 'Washa';

  @override
  String get askAskNotebook => 'Uliza daftari lako';

  @override
  String get askAskNotesQuestion => 'Uliza madokezo yako swali';

  @override
  String get askBack => 'Rudi';

  @override
  String get askNoOtherRetrievedNotes =>
      'Hakuna madokezo mengine yaliyopatikana';

  @override
  String get askTryAgain => 'Jaribu tena';

  @override
  String get designAnswer => 'Jibu';

  @override
  String get designOpenNote => 'Fungua dokezo';

  @override
  String get designSources => 'Vyanzo';

  @override
  String get editorAttachedImage => 'Picha iliyoambatishwa';

  @override
  String get editorCloseImage => 'Funga picha';

  @override
  String get editorCloseNote => 'Funga dokezo';

  @override
  String get editorDeleteNote => 'Futa dokezo';

  @override
  String get editorLoadingImage => 'Inapakia picha';

  @override
  String get editorMoreNoteActions => 'Vitendo zaidi vya dokezo';

  @override
  String get editorNoteBody => 'Mwili wa dokezo';

  @override
  String get editorNoteNotFound => 'Dokezo halijapatikana';

  @override
  String get editorNoteTitle => 'Kichwa cha dokezo';

  @override
  String get editorOpenedAtCitedPassage =>
      'Limefunguliwa kwenye kifungu kilichorejelewa.';

  @override
  String get editorRemoveImage => 'Ondoa picha';

  @override
  String get editorSeeRelatedNotes => 'Ona madokezo yanayohusiana';

  @override
  String get editorSomethingWentWrong => 'Hitilafu imetokea';

  @override
  String get editorTitle => 'Kichwa';

  @override
  String get editorWriteNote => 'Andika dokezo…';

  @override
  String get notebookBack => 'Rudi';

  @override
  String get notebookCancel => 'Ghairi';

  @override
  String get notebookCloseTagPicker => 'Funga kichaguzi cha lebo';

  @override
  String get notebookDelete => 'Futa';

  @override
  String get notebookTags => 'Lebo';

  @override
  String get notesAllNotes => 'Madokezo yote';

  @override
  String get notesGot => 'Nimeelewa';

  @override
  String get notesNoMatches => 'Hakuna matokeo yanayolingana';

  @override
  String get notesNoNotesYet => 'Bado hakuna madokezo';

  @override
  String get notesSomethingWentWrong => 'Hitilafu imetokea';

  @override
  String get settingsAdvancedDemo => 'Ya kina / Demo';

  @override
  String get settingsAndroidIosKeyKeptPlatforms =>
      'Kwenye Android na iOS, ufunguo huhifadhiwa kwenye hifadhi salama ya jukwaa — Keystore kwenye Android na Keychain kwenye iOS.';

  @override
  String get settingsAnswerGeneration => 'Uzalishaji wa majibu';

  @override
  String get settingsUseAnswerGeneration => 'Tumia utengenezaji wa majibu';

  @override
  String get settingsAnswerGenerationOn =>
      'Imewashwa. Modeli huandika majibu kwa ufunguo wako uliohifadhiwa.';

  @override
  String get settingsAnswerGenerationOnNoKey =>
      'Imewashwa. Hifadhi ufunguo hapa chini ili modeli iandike majibu yako.';

  @override
  String get settingsAnswerGenerationOff =>
      'Imezimwa. Majibu hutolewa kutoka madaftari yako, hata ukiwa na ufunguo uliohifadhiwa.';

  @override
  String get settingsAnswerGenerationOnePartCanUse =>
      'Uzalishaji wa majibu unaweza kutumia mtandao. Bila ufunguo, majibu hutolewa kwenye kifaa hiki. Ufunguo ukiwa umehifadhiwa na uzalishaji umewashwa, swali lako na vifungu vinavyotumika kujibu hutumwa kwa Groq. Utambuzi wa maandishi kwenye picha hutumia Google ML Kit, ambayo inaweza kutuma data ya matumizi na utendaji kwa Google.';

  @override
  String get settingsApiKey => 'Ufunguo wa API';

  @override
  String get settingsBack => 'Rudi';

  @override
  String get settingsBackUpRestoreClearNotes =>
      'Hifadhi nakala rudufu, rejesha, au futa madokezo yako.';

  @override
  String get settingsBackupRestore => 'Nakala rudufu na urejeshaji';

  @override
  String get settingsBrowserGaveNoPersistentStorageSo =>
      'Kivinjari hiki hakikutoa hifadhi ya kudumu, kwa hivyo madokezo yatapotea kichupo hiki kikifungwa.';

  @override
  String get settingsCancel => 'Ghairi';

  @override
  String get settingsCheckingIndex => 'Inakagua faharasa…';

  @override
  String get settingsChooseFileImport => 'Chagua faili la kuingiza';

  @override
  String get settingsChooseHowRepliesAreWritten =>
      'Chagua jinsi majibu yanavyoandikwa.';

  @override
  String get settingsChooseHowSynapseLooks => 'Chagua mwonekano wa Synapse';

  @override
  String get settingsClearAllNotes => 'Futa madokezo yote';

  @override
  String get settingsConfigureNotebook => 'Sanidi daftari lako.';

  @override
  String get settingsDark => 'Giza';

  @override
  String get settingsDeleteAll => 'Futa yote';

  @override
  String get settingsDeleteEveryNote => 'Futa kila dokezo?';

  @override
  String get settingsDeleteEveryNoteDeviceCannotBe =>
      'Futa kila dokezo kwenye kifaa hiki. Haiwezi kutenduliwa.';

  @override
  String get settingsDeletesEveryNoteDeviceReplacesThem =>
      'Hii hufuta kila dokezo kwenye kifaa hiki na kuyabadilisha na daftari la mfano. Haiwezi kutenduliwa.';

  @override
  String get settingsDeletesNotesHereLoadsSamplesInstead =>
      'Hufuta madokezo yaliyopo hapa na kupakia madokezo ya mfano badala yake.';

  @override
  String get settingsEmbedAnythingStillWaiting =>
      'Weka vekta kwa kila kitu kinachosubiri.';

  @override
  String get settingsEveryPassageIndexed => 'Kila kifungu kimewekewa faharasa';

  @override
  String get settingsExportNotebook => 'Hamisha daftari';

  @override
  String get settingsImportLastExportInstead =>
      'Ingiza hamisho la mwisho badala yake';

  @override
  String get settingsIndexNow => 'Weka faharasa sasa';

  @override
  String get settingsIndexStatus => 'Hali ya faharasa';

  @override
  String get settingsIndexStatusUnavailable => 'Hali ya faharasa haipatikani';

  @override
  String get settingsIndexing => 'Inaweka faharasa';

  @override
  String get settingsKeepEveryNoteSearchableByMeaning =>
      'Weka kila dokezo tayari kwa utafutaji wa vekta za maneno.';

  @override
  String get settingsKeyKeptDevicesSecureStorage =>
      'Kwenye Android na iOS, ufunguo huhifadhiwa kwenye hifadhi salama ya kifaa hiki. Kwenye wavuti huhifadhiwa kwenye hifadhi ya kipindi, na kitu chochote kinachofanya kazi kwenye ukurasa kinaweza kuusoma. Huondolewa tabo ikifungwa.';

  @override
  String get settingsKeySentOnlyProviderChooseSaving =>
      'Ufunguo hutumwa kwa Groq pekee. Kuhifadhi ufunguo tupu huondoa kwenye kifaa hiki.';

  @override
  String get settingsLight => 'Mwanga';

  @override
  String get settingsLoadSampleNotes => 'Pakia madokezo ya mfano';

  @override
  String get settingsManageNotes => 'Simamia madokezo';

  @override
  String get settingsNewNotesAreSearchableByKeyword =>
      'Madokezo mapya yanatafutika kwa neno muhimu mara moja. Uwekaji faharasa huongeza mpangilio wa vekta za maneno unaolinganisha maneno yanayoshirikiana. Haufahamu maana.';

  @override
  String get settingsNotebookCanLeaveAsOneFile =>
      'Daftari lako linaweza kutoka kama faili moja na kurudi vivyo hivyo. Kila kitu hapa kinabaki kwenye kifaa hiki.';

  @override
  String get settingsNotebookData => 'Daftari na data';

  @override
  String get settingsNotesAlreadyExistDiffer =>
      'Madokezo yaliyopo tayari yanayotofautiana';

  @override
  String get settingsOnePlainTextFileEveryNote =>
      'Faili moja la maandishi matupu lenye kila dokezo. Picha zimetajwa, hazijumulishwi.';

  @override
  String get settingsOpensDevicesOwnFileChooser =>
      'Hufungua kichaguzi cha faili cha kifaa hiki.';

  @override
  String get settingsPrivacyStorage => 'Faragha na hifadhi';

  @override
  String get settingsReadFileSynapseSavedMostRecently =>
      'Soma faili la mwisho lililohifadhiwa na Synapse.';

  @override
  String get settingsReadingNotes => 'Inasoma madokezo yako…';

  @override
  String get settingsReadyMadeNotebookTryingApp =>
      'Daftari lililo tayari kwa kujaribu programu.';

  @override
  String get settingsRemovesAllNotesFromDeviceIncluding =>
      'Hii huondoa madokezo yote kwenye kifaa hiki, ikiwa ni pamoja na madokezo ya mfano. Haiwezi kutenduliwa.';

  @override
  String get settingsReplaceNotebook => 'Badilisha daftari lako?';

  @override
  String get settingsReplaceNotes => 'Badilisha madokezo';

  @override
  String get settingsReplaceSampleNotes => 'Badilisha na madokezo ya mfano';

  @override
  String get settingsSampleNotes => 'Madokezo ya mfano';

  @override
  String get settingsSampleNotesTestingTools =>
      'Madokezo ya mfano na zana za majaribio.';

  @override
  String get settingsSaveKey => 'Hifadhi ufunguo';

  @override
  String get settingsSearchIndexing => 'Utafutaji na uwekaji faharasa';

  @override
  String get settingsSearchMatchesWordsMeaning =>
      'Utafutaji huchanganya mpangilio wa maneno muhimu na vekta za maneno.';

  @override
  String get settingsStoredDeviceOnlyNeverSentAnywhere =>
      'Huhifadhiwa kwenye kifaa hiki pekee. Hutumwa kwa Groq pekee unapouliza swali.';

  @override
  String get settingsSynapseAnswersFromNotesNoKey =>
      'Synapse hujibu kutokana na madokezo yako bila ufunguo wowote: jibu hutolewa kwenye kifaa hiki. Ufunguo huruhusu modeli kuandika jibu badala yake — bado likijengwa kutokana na madokezo yako tu, na bado likirejelewa.';

  @override
  String get settingsSynapseLocalFirstNotebookKeptDevice =>
      'Synapse inatanguliza uhifadhi wa hapa kwenye kifaa. Kitabu chako kinabaki kwenye kifaa hiki. Hakuna akaunti ya Synapse, na Synapse hairushi kitabu chako.';

  @override
  String get settingsSystem => 'Mfumo';

  @override
  String get settingsTheyAreAlreadySearchableByKeyword =>
      'Yanatafutika tayari kwa neno muhimu.';

  @override
  String get settingsToolsTestingDemonstrationsTheseActionsChange =>
      'Zana za majaribio na maonyesho. Vitendo hivi hubadilisha daftari kwenye kifaa hiki.';

  @override
  String get settingsVersionImportedOneDiffer =>
      'Toleo lako linatofautiana na lile lililoingizwa.';

  @override
  String get settingsWebThereNoSecureStorageAvailable =>
      'Kwenye wavuti hakuna hifadhi salama inayopatikana kwa ukurasa. Ufunguo huhifadhiwa kwenye hifadhi ya kipindi, na kitu chochote kwenye ukurasa kinaweza kuusoma. Huondolewa tabo ikifungwa. Tumia ufunguo wenye kikomo, au usitumie ufunguo, kwenye wavuti.';

  @override
  String get settingsWhereApiKeyLives =>
      'Mahali ufunguo wako wa API unahifadhiwa';

  @override
  String get settingsWhereNotesKeyAreKept =>
      'Mahali madokezo yako na ufunguo wako huhifadhiwa.';

  @override
  String get settingsWhereNotesLive => 'Mahali madokezo yako yalipo';

  @override
  String get shellCancel => 'Ghairi';

  @override
  String get shellDeleteSelectedNotes => 'Futa madokezo yaliyochaguliwa';

  @override
  String get askEmptyBody =>
      'Majibu hutegemea madokezo yako pekee, na huweka viungo vya vifungu yaliyotumia. Ikiwa madokezo yako hayana taarifa za kutosha, utaelezwa badala ya kupata kubuni.';

  @override
  String get notesSearchLabel => 'Tafuta madokezo yako';

  @override
  String get notebookTagPickerLabel => 'Tafuta au unda lebo';

  @override
  String get notebookTagPickerHint => 'Tafuta au unda lebo…';

  @override
  String get designUngrounded =>
      'Madokezo yako hayajibu hili. Hakuna kilichozalishwa, kwa sababu jibu halingetoka kwenye madokezo hayo.';

  @override
  String get designUncited => 'Hakuna madokezo yaliyorejelewa na jibu hili.';

  @override
  String get designGroundedCaption =>
      'Kulingana na taarifa zilizo kwenye madokezo yako.';

  @override
  String get editorNoteNotFoundBody =>
      'Dokezo hili haliko kwenye daftari lako. Huenda lilifutwa, au kiungo kimepitwa na wakati.';

  @override
  String get notebookSaveFailedBody =>
      'Dokezo halikuweza kuhifadhiwa, kwa hivyo mabadiliko yako ya mwisho yako kwenye dokezo lenyewe tu. Lifungue na ujaribu tena.';

  @override
  String get notebookNoTagsYet =>
      'Bado hakuna lebo kwenye dokezo hili. Andika jina hapo juu ili kuongeza moja.';

  @override
  String get notesSearchEmptyBody =>
      'Andika neno au kifungu cha maneno. Matokeo hupangwa kwa umuhimu na hufungua dokezo lilikotoka.';

  @override
  String get notesEmptyBody =>
      'Andika nota yako ya kwanza. Inabaki kwenye kifaa hiki na huorodheshwa hapa, kwa hivyo unaweza kuitafuta kwa neno muhimu au kwa ufanano wa vekta za maneno, na kuiuliza maswali, na viungo vya vifungu ambavyo jibu lilitumia.';

  @override
  String get settingsDemoAddsSamples =>
      'Huongeza madokezo ya mfano kwenye daftari tupu.';

  @override
  String get notebookNoRelatedYet =>
      'Hakuna kingine kwenye daftari lako kilicho karibu na dokezo hili bado.';

  @override
  String get notebookLookingForRelated => 'Inatafuta madokezo yanayohusiana…';

  @override
  String get errorGeneric => 'Hitilafu imetokea.';

  @override
  String get errorStorage =>
      'Imeshindwa kusoma madokezo yako. Anzisha upya programu.';

  @override
  String get errorNoteNotFound => 'Dokezo hilo haliko kwenye daftari lako.';

  @override
  String get errorNetwork => 'Inaonekana hauko mtandaoni.';

  @override
  String get errorInvalidKey =>
      'Ufunguo huo wa API umekataliwa. Uangalie kisha ujaribu tena.';

  @override
  String get errorRateLimited =>
      'Mtoa huduma ameweka kikomo cha maombi. Jaribu tena baada ya muda mfupi.';

  @override
  String get errorProvider =>
      'Mtoa huduma wa modeli amerejesha jibu lisiloweza kutumika.';

  @override
  String get errorEmbeddingMismatch =>
      'Inaweka faharasa ya madokezo yako upya kwa embeda mpya.';

  @override
  String get errorDemoConflict => 'Madokezo ya mfano hayakuweza kuongezwa.';

  @override
  String get errorImagePickCancelled => 'Hakuna picha iliyochaguliwa.';

  @override
  String get errorUnreadableAttachment => 'Picha hiyo haikuweza kusomwa.';

  @override
  String get errorAttachmentTooLarge => 'Picha hiyo ni kubwa mno kuambatishwa.';

  @override
  String get errorPhotoPermission =>
      'Synapse haikuweza kufungua picha zako. Ruhusu ufikiaji kwenye Mipangilio na ujaribu tena.';

  @override
  String get errorTextRecognition =>
      'Maandishi hayakuweza kusomwa kutoka kwenye picha hiyo.';

  @override
  String get errorNotebookTransfer =>
      'Faili hilo la daftari halikuweza kusomwa.';

  @override
  String get errorExportFailed => 'Uhamishaji umeshindikana.';

  @override
  String get errorImportFailed => 'Uingizaji umeshindikana.';

  @override
  String get errorExportUnreadable => 'Faili hilo halikuweza kusomwa.';

  @override
  String get errorClearNotes => 'Imeshindwa kufuta madokezo.';

  @override
  String get errorLoadSamples => 'Imeshindwa kupakia madokezo ya mfano.';

  @override
  String get errorIndexingFailed => 'Uwekaji faharasa umeshindikana.';

  @override
  String get errorTagsUnreadable => 'Lebo zako hazikuweza kusomwa.';

  @override
  String notesSampleLoaded(int count) {
    return 'Madokezo $count ya mfano yamepakiwa ili kuwe na kitu cha kutafuta. Ni madokezo ya kawaida — yahariri au yafute kwa uhuru, au uyaondoe kwenye Mipangilio.';
  }

  @override
  String notesPendingIndex(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Vifungu $count bado havijawekewa faharasa. Vinaweza kutafutwa kwa neno muhimu sasa.',
      one: 'Kifungu 1 bado hakijawekewa faharasa. Kinaweza kutafutwa kwa neno muhimu sasa.',
    );
    return '$_temp0';
  }

  @override
  String notesNoMatchesBody(String query) {
    return 'Hakuna chochote kwenye madokezo yako kinacholingana na “$query”. Jaribu maneno mengine, au kifungu cha maneno unachokumbuka uliandika.';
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
      other: 'Lebo $count',
      one: 'Lebo 1',
    );
    return '$_temp0';
  }

  @override
  String settingsPendingIndexTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vifungu $count bado kuwekewa faharasa',
      one: 'Kifungu 1 bado kuwekewa faharasa',
    );
    return '$_temp0';
  }

  @override
  String notebookCreateTag(String name) {
    return 'Unda #$name';
  }

  @override
  String notebookRemoveTag(String name) {
    return 'Ondoa #$name';
  }

  @override
  String settingsDeletedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Madokezo $count yamefutwa.',
      one: 'Dokezo 1 limefutwa.',
    );
    return '$_temp0';
  }

  @override
  String get editorImageUnavailable => 'Picha haipatikani';

  @override
  String get editorImageUnreadable => 'Picha haikuweza kusomwa.';

  @override
  String get editorImageNotShown =>
      'Picha haipatikani: picha hii haikuweza kuonyeshwa.';

  @override
  String settingsReplyModel(String model, String baseUrl) {
    return 'Ufunguo ukiwa umehifadhiwa, majibu huandikwa na $model kupitia $baseUrl.';
  }

  @override
  String designCitationLabel(int marker) {
    return 'Marejeo $marker';
  }

  @override
  String get settingsThisFile => 'Faili hili';

  @override
  String settingsPlanLine(String fileName, String summary) {
    return '$fileName: $summary';
  }

  @override
  String settingsReplaceConflict(String title) {
    return 'Badilisha “$title” na toleo lililoingizwa';
  }

  @override
  String settingsImagesNamed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Faili hili linataja picha $count lakini halizijumulishi.',
      one: 'Faili hili linataja picha 1 lakini halijumulishi.',
    );
    return '$_temp0';
  }

  @override
  String settingsUnchangedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Madokezo $count tayari ni sawa na yanaachwa kama yalivyo.',
      one: 'Dokezo 1 tayari ni sawa na linaachwa kama lilivyo.',
    );
    return '$_temp0';
  }

  @override
  String settingsImportCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'madokezo $count',
      one: 'dokezo 1',
    );
    return 'Ingiza $_temp0';
  }

  @override
  String settingsWouldExport(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'madokezo $count',
      one: 'dokezo 1',
    );
    return 'Hii ingehamisha $_temp0.';
  }

  @override
  String settingsPlanAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Madokezo $count mapya yangeongezwa.',
      one: 'Dokezo 1 jipya lingeongezwa.',
    );
    return '$_temp0';
  }

  @override
  String settingsPlanUnchanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Madokezo $count tayari ni sawa.',
      one: 'Dokezo 1 tayari ni sawa.',
    );
    return '$_temp0';
  }

  @override
  String settingsPlanConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Madokezo $count yapo na yanatofautiana — chagua hapa chini.',
      one: 'Dokezo 1 lipo na linatofautiana — chagua hapa chini.',
    );
    return '$_temp0';
  }

  @override
  String get settingsPlanNoNotes => 'Faili hili halina madokezo.';

  @override
  String settingsMissingFields(String fields) {
    return 'Faili hili halina: $fields.';
  }

  @override
  String settingsExportedAs(int count, String fileName) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Madokezo $count yamehamishwa kama $fileName.',
      one: 'Dokezo 1 limehamishwa kama $fileName.',
    );
    return '$_temp0';
  }

  @override
  String settingsExportedImagesOmitted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Picha $count zimetajwa humo lakini hazijajumulishwa.',
      one: 'Picha 1 imetajwa humo lakini haijajumulishwa.',
    );
    return '$_temp0';
  }

  @override
  String settingsImportedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Madokezo $count yameingizwa.',
      one: 'Dokezo 1 limeingizwa.',
    );
    return '$_temp0';
  }

  @override
  String settingsReplacedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Madokezo $count yamebadilishwa.',
      one: 'Dokezo 1 limebadilishwa.',
    );
    return '$_temp0';
  }

  @override
  String get settingsNothingWritten => 'Hakuna kilichoandikwa.';

  @override
  String settingsConflictsKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Madokezo $count yenye migongano yaliachwa kama yalivyo.',
      one: 'Dokezo 1 lenye mgongano liliachwa kama lilivyo.',
    );
    return '$_temp0';
  }

  @override
  String settingsImagesOmitted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Picha $count kwenye faili hili hazikujumulishwa.',
      one: 'Picha 1 kwenye faili hili haikujumulishwa.',
    );
    return '$_temp0';
  }

  @override
  String get editorUntitledNote => 'Dokezo lisilo na kichwa';

  @override
  String get titleLanguage => 'Lugha';

  @override
  String get settingsLanguage => 'Lugha';

  @override
  String get settingsLanguageSubtitle => 'Lugha inayotumika na Synapse.';

  @override
  String languageSystemSubtitle(String language) {
    return 'Inafuata kifaa chako: $language';
  }

  @override
  String languageExplanation(int count) {
    return 'Synapse inapatikana katika lugha $count. Kiolesura, pamoja na mpangilio wa nambari na tarehe, hufuata lugha unayochagua.';
  }

  @override
  String get askAskQuestionSeePassagesBehindIts =>
      'Uliza swali ili uone vifungu vinavyounga mkono jibu lake.';

  @override
  String get askNoteUnavailable => 'Dokezo halipatikani';

  @override
  String get askThereNoOtherRetrievedPassagesAnswer =>
      'Hakuna vifungu vingine vilivyopatikana kwa jibu hili.';

  @override
  String get designAddNote => 'Ongeza dokezo';

  @override
  String get designCited => 'Bila marejeo';

  @override
  String get designCitedNote => 'Dokezo lililorejelewa';

  @override
  String get designDeselectNote => 'Ondoa uteuzi wa dokezo';

  @override
  String get designNewNote => 'Dokezo jipya';

  @override
  String get designRetrievedNote => 'Dokezo lililopatikana';

  @override
  String get designSelectNote => 'Chagua dokezo';

  @override
  String get editorBulletedList => 'Orodha yenye vitone';

  @override
  String get editorEditNote => 'Hariri dokezo';

  @override
  String get editorEditingToolbar => 'Upau wa kuhariri';

  @override
  String get editorNoteCouldSavedTextStillHere =>
      'Dokezo lako halikuweza kuhifadhiwa. Maandishi yako bado yapo hapa — jaribu tena.';

  @override
  String get editorNumberedList => 'Orodha yenye nambari';

  @override
  String get editorPaperColour => 'Rangi ya karatasi';

  @override
  String get editorReadNote => 'Soma dokezo';

  @override
  String get editorSavedNotebook => 'Limehifadhiwa kwenye daftari lako.';

  @override
  String get notebookDeleteNote => 'Futa dokezo hili?';

  @override
  String get notebookNearlySameNote => 'Karibu kufanana na dokezo hili';

  @override
  String get notesCloseSearch => 'Funga utafutaji';

  @override
  String get notesDeleteFailed =>
      'Imeshindwa kufuta dokezo hilo. Dokezo lako bado lipo.';

  @override
  String get notesDeselectNote => 'Ondoa uteuzi wa dokezo';

  @override
  String get notesSelectNote => 'Chagua dokezo';

  @override
  String get settingsAskingDeviceFile => 'Inaomba faili kwenye kifaa hiki…';

  @override
  String get settingsDeviceWritingReadingSearchingNotes =>
      'Kwenye kifaa hiki. Kuandika, kusoma na kutafuta madokezo yako hufanya kazi bila mtandao. Madokezo yako hayarushiwi.';

  @override
  String get settingsHideKey => 'Ficha ufunguo';

  @override
  String get settingsKeyRemovedAnswersWillExtractedFrom =>
      'Ufunguo umeondolewa. Majibu yatatolewa kutoka kwenye madokezo yako.';

  @override
  String get settingsKeySavedDevice =>
      'Ufunguo umehifadhiwa kwenye kifaa hiki.';

  @override
  String get settingsNoKeySavedAnswersExtractedFrom =>
      'Hakuna ufunguo uliohifadhiwa. Majibu hutolewa kutoka kwenye madokezo yako.';

  @override
  String get settingsNothingWaitingIndexed =>
      'Hakuna kilichokuwa kikisubiri kuwekewa faharasa.';

  @override
  String get settingsReadingLastExportSynapseSaved =>
      'Inasoma hamisho la mwisho lililohifadhiwa na Synapse…';

  @override
  String get settingsShowKey => 'Onyesha ufunguo';

  @override
  String designUngroundedBody(int count, String markers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Sehemu ya jibu hili inarejelea vifungu $markers ambavyo havikuwahi kuwa kwenye madokezo yaliyotafutwa. Chukulia madai hayo kama yasiyoungwa mkono.',
      one:
          'Sehemu ya jibu hili inarejelea kifungu $markers ambacho hakikuwahi kuwa kwenye madokezo yaliyotafutwa. Chukulia madai hayo kama yasiyoungwa mkono.',
    );
    return '$_temp0';
  }

  @override
  String designViewOtherNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ona madokezo mengine $count yaliyopatikana',
      one: 'Ona dokezo lingine lililopatikana',
    );
    return '$_temp0';
  }

  @override
  String get askAnswerIncompleteBody =>
      'Jibu halikukamilika, kwa hivyo hakuna vifungu vilivyopatikana vya kuonyesha.';

  @override
  String get askAllPassagesInSourcesBody =>
      'Vifungu vyote vilivyopatikana kwa jibu hili vinaonyeshwa tayari kwenye Vyanzo.';

  @override
  String settingsBrowserStorageBody(String mode) {
    return 'Kwenye kifaa hiki, kwa kutumia hifadhi ya kivinjari ya “$mode”.';
  }

  @override
  String get settingsNothingUploadedBody => 'Madokezo yako hayarushiwi.';

  @override
  String get editorBold => 'Herufi nene';

  @override
  String get editorHeading => 'Kichwa';

  @override
  String get editorChecklist => 'Orodha ya ukaguzi';

  @override
  String get designUncitedBody =>
      'Jibu hili halirejelei kifungu chochote, kwa hivyo haliwezi kuhusishwa na dokezo lolote.';

  @override
  String get settingsAppearance => 'Mwonekano';

  @override
  String get titleHowItWorks => 'Jinsi Synapse inavyofanya kazi';

  @override
  String get settingsHowItWorks => 'Jinsi Synapse inavyofanya kazi';

  @override
  String get settingsHowItWorksSubtitle =>
      'Kuandika, kutafuta na kuuliza, katika ukurasa mmoja.';

  @override
  String get languageSystemDefault => 'Chaguo-msingi la mfumo';

  @override
  String get askAnswering => 'Inajibu';

  @override
  String get askSubmit => 'Uliza';

  @override
  String get askGeneratedWithKey => 'Imetengenezwa kwa ufunguo wako wa API';

  @override
  String get askExtractedFromNotes => 'Imetolewa kutoka madaftari yako';

  @override
  String get notesLibraryTitle => 'Maktaba yako';

  @override
  String notesLibraryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'nota $count',
      one: 'nota 1',
    );
    return '$_temp0';
  }

  @override
  String get notesSearchAction => 'Tafuta';

  @override
  String get matchByKeywords => 'Imepatikana kwa maneno muhimu';

  @override
  String get matchByMeaning => 'Imepatikana kwa vekta za maneno';

  @override
  String get matchByBoth => 'Imepatikana kwa zote mbili';

  @override
  String get matchFallback => 'Imepatikana';

  @override
  String get howItWorksIntro =>
      'Daftari linalobaki kwenye kifaa hiki, na linaweza kujibu maswali kuhusu ulichoandika.';

  @override
  String get howItWorksWritingTitle => 'Kuandika';

  @override
  String get howItWorksWritingBody =>
      'Nota ni ukurasa. Andika kwa uhuru; huhifadhiwa unapoandika, kwenye kifaa hiki.';

  @override
  String get howItWorksFindingTitle => 'Kutafuta';

  @override
  String get howItWorksFindingBody =>
      'Utafutaji unalinganisha maneno unayochapa na maana ya ulichoandika, kwa wakati mmoja. Kila tokeo hueleza lipi lililipata.';

  @override
  String get howItWorksAskingTitle => 'Kuuliza';

  @override
  String get howItWorksAskingBody =>
      'Ask hujibu kutoka madaftari yako mwenyewe na huonyesha vifungu vilivyotumika. Ikiwa madaftari yako hayajajibu swali, husema hivyo badala ya kubahatisha.';

  @override
  String get howItWorksTwoWaysTitle => 'Njia mbili za kujibu';

  @override
  String get howItWorksTwoWaysBody =>
      'Bila ufunguo wa API, jibu hutolewa kutoka madaftari yako — maandishi yaliyochaguliwa kutoka ulichoandika. Ukiwa na ufunguo, modeli huandika jibu, vyanzo vile vile vikionyeshwa. Ufunguo ni wa hiari.';

  @override
  String get howItWorksDataTitle => 'Data yako';

  @override
  String get howItWorksDataBody =>
      'Hakuna akaunti, na Synapse hairushi kitabu chako. Uzalishaji ukiwa umewashwa na ufunguo umehifadhiwa, swali lako na vifungu vilivyochaguliwa hutumwa kwa Groq. Utambuzi wa maandishi kwenye picha hutumia Google ML Kit, ambayo inaweza kutuma data ya matumizi na utendaji kwa Google.';

  @override
  String get howItWorksSeePrivacy =>
      'Mahali madaftari yako na ufunguo wako huhifadhiwa';

  @override
  String get howItWorksAddKey => 'Ongeza ufunguo wa API';

  @override
  String get editorItalic => 'Mteremko';

  @override
  String get editorCode => 'Msimbo';

  @override
  String get editorImage => 'Picha';

  @override
  String get editorTags => 'Lebo';

  @override
  String notebookDeleteNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Futa nota $count?',
      one: 'Futa nota hii?',
    );
    return '$_temp0';
  }

  @override
  String notebookDeleteNoteBody(String title) {
    return '«$title» na maingizo yake ya faharasa yataondolewa. Hili haliwezi kutenduliwa.';
  }

  @override
  String notebookDeleteNotesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Nota $count na maingizo yao ya faharasa yataondolewa. Hili haliwezi kutenduliwa.',
      one: 'Nota 1 na maingizo yake ya faharasa yataondolewa. Hili haliwezi kutenduliwa.',
    );
    return '$_temp0';
  }

  @override
  String get designShare => 'Shiriki';

  @override
  String get designThinking => 'Inafikiri…';

  @override
  String designCitedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'nota $count zilizonukuliwa',
      one: 'nota 1 iliyonukuliwa',
    );
    return '$_temp0';
  }

  @override
  String designCitedPassages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vifungu $count',
      one: 'kifungu 1',
    );
    return '$_temp0';
  }

  @override
  String designImageNotAvailable(String name) {
    return 'Picha haipatikani: $name';
  }

  @override
  String editorPaperTone(String name) {
    return 'Karatasi $name';
  }

  @override
  String settingsDemoLoaded(int notes, int passages) {
    String _temp0 = intl.Intl.pluralLogic(
      notes,
      locale: localeName,
      other: 'Nota $notes za mfano zimepakiwa',
      one: 'Nota 1 ya mfano imepakiwa',
    );
    String _temp1 = intl.Intl.pluralLogic(
      passages,
      locale: localeName,
      other: 'vifungu $passages vimeorodheshwa',
      one: 'kifungu 1 kimeorodheshwa',
    );
    return '$_temp0 na $_temp1. Fungua kichupo cha Uliza.';
  }

  @override
  String settingsIndexedPassages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vifungu $count vimeorodheshwa.',
      one: 'Kifungu 1 kimeorodheshwa.',
    );
    return '$_temp0';
  }

  @override
  String settingsIndexedRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vifungu $count vimebaki.',
      one: 'Kifungu 1 kimebaki.',
    );
    return '$_temp0';
  }

  @override
  String settingsKeySavedModel(String model) {
    return 'Ufunguo umehifadhiwa. Majibu yataandikwa na $model.';
  }

  @override
  String askSavedDate(String date) {
    return 'Ilihifadhiwa $date';
  }
}
