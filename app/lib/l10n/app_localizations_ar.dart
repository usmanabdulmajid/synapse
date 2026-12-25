// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'Synapse';

  @override
  String get navNotes => 'الملاحظات';

  @override
  String get navAsk => 'اسأل';

  @override
  String get navSettings => 'الإعدادات';

  @override
  String get titleNotes => 'الملاحظات';

  @override
  String get titleNote => 'ملاحظة';

  @override
  String get titleRelatedNotes => 'ملاحظات ذات صلة';

  @override
  String get titleNewNote => 'ملاحظة جديدة';

  @override
  String get titleAsk => 'اسأل';

  @override
  String get titleOtherRetrievedNotes => 'ملاحظات أخرى مسترجعة';

  @override
  String get titleSettings => 'الإعدادات';

  @override
  String get titleAnswerGeneration => 'توليد الإجابات';

  @override
  String get titleSearchIndexing => 'البحث والفهرسة';

  @override
  String get titleNotebookData => 'دفتر الملاحظات والبيانات';

  @override
  String get titlePrivacyStorage => 'الخصوصية والتخزين';

  @override
  String get titleAdvancedDemo => 'متقدم / تجريبي';

  @override
  String get actionRetry => 'حاول مرة أخرى';

  @override
  String get actionDelete => 'حذف';

  @override
  String notesSelected(int count) {
    return 'تم تحديد $count';
  }

  @override
  String get askAddApiKey => 'إضافة مفتاح API';

  @override
  String get askAnswerGenerationInactive => 'توليد الإجابات غير مفعّل';

  @override
  String get askEnableAnswerGeneration => 'تفعيل';

  @override
  String get askAskNotebook => 'اسأل دفتر ملاحظاتك';

  @override
  String get askAskNotesQuestion => 'اطرح سؤالًا على ملاحظاتك';

  @override
  String get askBack => 'رجوع';

  @override
  String get askNoOtherRetrievedNotes => 'لا توجد ملاحظات أخرى مسترجعة';

  @override
  String get askTryAgain => 'حاول مرة أخرى';

  @override
  String get designAnswer => 'الإجابة';

  @override
  String get designOpenNote => 'فتح الملاحظة';

  @override
  String get designSources => 'المصادر';

  @override
  String get editorAttachedImage => 'صورة مرفقة';

  @override
  String get editorCloseImage => 'إغلاق الصورة';

  @override
  String get editorCloseNote => 'إغلاق الملاحظة';

  @override
  String get editorDeleteNote => 'حذف الملاحظة';

  @override
  String get editorLoadingImage => 'جارٍ تحميل الصورة';

  @override
  String get editorMoreNoteActions => 'مزيد من إجراءات الملاحظة';

  @override
  String get editorNoteBody => 'نص الملاحظة';

  @override
  String get editorNoteNotFound => 'الملاحظة غير موجودة';

  @override
  String get editorNoteTitle => 'عنوان الملاحظة';

  @override
  String get editorOpenedAtCitedPassage => 'فُتحت عند المقطع المُستشهد به.';

  @override
  String get editorRemoveImage => 'إزالة الصورة';

  @override
  String get editorSeeRelatedNotes => 'عرض الملاحظات ذات الصلة';

  @override
  String get editorSomethingWentWrong => 'حدث خطأ ما';

  @override
  String get editorTitle => 'العنوان';

  @override
  String get editorWriteNote => 'اكتب ملاحظة…';

  @override
  String get notebookBack => 'رجوع';

  @override
  String get notebookCancel => 'إلغاء';

  @override
  String get notebookCloseTagPicker => 'إغلاق منتقي الوسوم';

  @override
  String get notebookDelete => 'حذف';

  @override
  String get notebookTags => 'الوسوم';

  @override
  String get notesAllNotes => 'كل الملاحظات';

  @override
  String get notesGot => 'فهمت';

  @override
  String get notesNoMatches => 'لا توجد نتائج مطابقة';

  @override
  String get notesNoNotesYet => 'لا توجد ملاحظات بعد';

  @override
  String get notesSomethingWentWrong => 'حدث خطأ ما';

  @override
  String get settingsAdvancedDemo => 'متقدم / تجريبي';

  @override
  String get settingsAndroidIosKeyKeptPlatforms =>
      'على Android وiOS، يُحفظ المفتاح في التخزين الآمن للنظام — Keystore على Android وKeychain على iOS.';

  @override
  String get settingsAnswerGeneration => 'توليد الإجابات';

  @override
  String get settingsUseAnswerGeneration => 'استخدام توليد الإجابات';

  @override
  String get settingsAnswerGenerationOn =>
      'مفعّل. يكتب نموذج الإجابات باستخدام مفتاحك المحفوظ.';

  @override
  String get settingsAnswerGenerationOnNoKey =>
      'مفعّل. احفظ مفتاحًا أدناه ليكتب نموذج إجاباتك.';

  @override
  String get settingsAnswerGenerationOff =>
      'متوقف. تُستخرج الإجابات من ملاحظاتك حتى عندما يكون هناك مفتاح محفوظ.';

  @override
  String get settingsAnswerGenerationOnePartCanUse =>
      'يمكن أن يستخدم توليد الإجابات الشبكة. بدون مفتاح، تُستخرج الإجابات على هذا الجهاز. عند حفظ مفتاح وتشغيل توليد الإجابات، يُرسل سؤالك والمقاطع المستخدمة للإجابة إلى Groq. يستخدم التعرف على النص في الصور Google ML Kit، وقد يرسل ML Kit بيانات الاستخدام والأداء إلى Google.';

  @override
  String get settingsApiKey => 'مفتاح API';

  @override
  String get settingsBack => 'رجوع';

  @override
  String get settingsBackUpRestoreClearNotes =>
      'نسخ ملاحظاتك احتياطيًا، أو استعادتها، أو مسحها.';

  @override
  String get settingsBackupRestore => 'النسخ الاحتياطي والاستعادة';

  @override
  String get settingsBrowserGaveNoPersistentStorageSo =>
      'لم يمنح هذا المتصفح تخزينًا دائمًا، لذا ستُفقد الملاحظات عند إغلاق علامة التبويب.';

  @override
  String get settingsCancel => 'إلغاء';

  @override
  String get settingsCheckingIndex => 'جارٍ فحص الفهرس…';

  @override
  String get settingsChooseFileImport => 'اختر ملفًا لاستيراده';

  @override
  String get settingsChooseHowRepliesAreWritten => 'اختر طريقة كتابة الردود.';

  @override
  String get settingsChooseHowSynapseLooks => 'اختر مظهر Synapse';

  @override
  String get settingsClearAllNotes => 'مسح كل الملاحظات';

  @override
  String get settingsConfigureNotebook => 'اضبط دفتر ملاحظاتك.';

  @override
  String get settingsDark => 'داكن';

  @override
  String get settingsDeleteAll => 'حذف الكل';

  @override
  String get settingsDeleteEveryNote => 'حذف كل الملاحظات؟';

  @override
  String get settingsDeleteEveryNoteDeviceCannotBe =>
      'حذف كل الملاحظات على هذا الجهاز. لا يمكن التراجع عن ذلك.';

  @override
  String get settingsDeletesEveryNoteDeviceReplacesThem =>
      'يحذف هذا كل الملاحظات على هذا الجهاز ويستبدلها بدفتر الملاحظات النموذجي. لا يمكن التراجع عن ذلك.';

  @override
  String get settingsDeletesNotesHereLoadsSamplesInstead =>
      'يحذف الملاحظات هنا ويحمّل النماذج بدلًا منها.';

  @override
  String get settingsEmbedAnythingStillWaiting =>
      'تضمين كل ما لا يزال في الانتظار.';

  @override
  String get settingsEveryPassageIndexed => 'كل مقطع مفهرس';

  @override
  String get settingsExportNotebook => 'تصدير دفتر الملاحظات';

  @override
  String get settingsImportLastExportInstead =>
      'استيراد آخر تصدير بدلًا من ذلك';

  @override
  String get settingsIndexNow => 'فهرسة الآن';

  @override
  String get settingsIndexStatus => 'حالة الفهرسة';

  @override
  String get settingsIndexStatusUnavailable => 'حالة الفهرسة غير متاحة';

  @override
  String get settingsIndexing => 'الفهرسة';

  @override
  String get settingsKeepEveryNoteSearchableByMeaning =>
      'أبقِ كل ملاحظة جاهزة للبحث بمتجهات الكلمات.';

  @override
  String get settingsKeyKeptDevicesSecureStorage =>
      'على Android و iOS يُحفظ المفتاح في التخزين الآمن لهذا الجهاز. على الويب يُحفظ في تخزين الجلسة، ويمكن لأي شيء يعمل على الصفحة قراءته. يُحذف عند إغلاق علامة التبويب.';

  @override
  String get settingsKeySentOnlyProviderChooseSaving =>
      'لا يُرسل المفتاح إلا إلى Groq. حفظ مفتاح فارغ يحذفه من هذا الجهاز.';

  @override
  String get settingsLight => 'فاتح';

  @override
  String get settingsLoadSampleNotes => 'تحميل ملاحظات نموذجية';

  @override
  String get settingsManageNotes => 'إدارة الملاحظات';

  @override
  String get settingsNewNotesAreSearchableByKeyword =>
      'الملاحظات الجديدة قابلة للبحث بالكلمات المفتاحية فورًا. تضيف الفهرسة ترتيبًا بمتجهات الكلمات يقارن الكلمات المشتركة. لا يفهم المعنى.';

  @override
  String get settingsNotebookCanLeaveAsOneFile =>
      'يمكن أن يخرج دفتر ملاحظاتك في ملف واحد ويعود بالطريقة نفسها. كل ما هنا يبقى على هذا الجهاز.';

  @override
  String get settingsNotebookData => 'دفتر الملاحظات والبيانات';

  @override
  String get settingsNotesAlreadyExistDiffer => 'ملاحظات موجودة بالفعل وتختلف';

  @override
  String get settingsOnePlainTextFileEveryNote =>
      'ملف نصي واحد يضم كل الملاحظات. الصور مُسمّاة وغير مُضمّنة.';

  @override
  String get settingsOpensDevicesOwnFileChooser =>
      'يفتح منتقي الملفات الخاص بهذا الجهاز.';

  @override
  String get settingsPrivacyStorage => 'الخصوصية والتخزين';

  @override
  String get settingsReadFileSynapseSavedMostRecently =>
      'قراءة الملف الذي حفظه Synapse مؤخرًا.';

  @override
  String get settingsReadingNotes => 'جارٍ قراءة ملاحظاتك…';

  @override
  String get settingsReadyMadeNotebookTryingApp =>
      'دفتر ملاحظات جاهز لتجربة التطبيق.';

  @override
  String get settingsRemovesAllNotesFromDeviceIncluding =>
      'يزيل هذا كل الملاحظات من هذا الجهاز، بما في ذلك أي ملاحظات نموذجية. لا يمكن التراجع عن ذلك.';

  @override
  String get settingsReplaceNotebook => 'استبدال دفتر الملاحظات؟';

  @override
  String get settingsReplaceNotes => 'استبدال الملاحظات';

  @override
  String get settingsReplaceSampleNotes => 'الاستبدال بالملاحظات النموذجية';

  @override
  String get settingsSampleNotes => 'ملاحظات نموذجية';

  @override
  String get settingsSampleNotesTestingTools =>
      'ملاحظات نموذجية وأدوات اختبار.';

  @override
  String get settingsSaveKey => 'حفظ المفتاح';

  @override
  String get settingsSearchIndexing => 'البحث والفهرسة';

  @override
  String get settingsSearchMatchesWordsMeaning =>
      'يجمع البحث بين ترتيب الكلمات المفتاحية وترتيب متجهات الكلمات.';

  @override
  String get settingsStoredDeviceOnlyNeverSentAnywhere =>
      'مخزّن على هذا الجهاز فقط. يُرسل إلى Groq فقط عندما تطرح سؤالًا.';

  @override
  String get settingsSynapseAnswersFromNotesNoKey =>
      'يجيب Synapse من ملاحظاتك دون أي مفتاح: يُستخرج الرد على هذا الجهاز. ويتيح المفتاح لنموذج أن يكتب الرد بدلًا من ذلك — ولا يزال مبنيًا من ملاحظاتك وحدها، ومدعومًا بالاستشهادات.';

  @override
  String get settingsSynapseLocalFirstNotebookKeptDevice =>
      'يعطي Synapse الأولوية للتخزين المحلي. يبقى دفترك على هذا الجهاز. لا يوجد حساب Synapse، ولا يرفع Synapse دفترك.';

  @override
  String get settingsSystem => 'النظام';

  @override
  String get settingsTheyAreAlreadySearchableByKeyword =>
      'إنها قابلة للبحث بالكلمات المفتاحية بالفعل.';

  @override
  String get settingsToolsTestingDemonstrationsTheseActionsChange =>
      'أدوات للاختبار والعروض التوضيحية. تغيّر هذه الإجراءات دفتر الملاحظات على هذا الجهاز.';

  @override
  String get settingsVersionImportedOneDiffer =>
      'نسختك والنسخة المستوردة مختلفتان.';

  @override
  String get settingsWebThereNoSecureStorageAvailable =>
      'على الويب لا يتوفر تخزين آمن للصفحة. يُحفظ المفتاح في تخزين الجلسة، ويمكن لأي شيء يعمل على الصفحة قراءته. يُحذف عند إغلاق علامة التبويب. استخدم مفتاحًا مقيّدًا أو بلا مفتاح على الويب.';

  @override
  String get settingsWhereApiKeyLives => 'أين يُحفظ مفتاح API الخاص بك';

  @override
  String get settingsWhereNotesKeyAreKept => 'أين تُحفظ ملاحظاتك ومفتاحك.';

  @override
  String get settingsWhereNotesLive => 'أين تُحفظ ملاحظاتك';

  @override
  String get shellCancel => 'إلغاء';

  @override
  String get shellDeleteSelectedNotes => 'حذف الملاحظات المحددة';

  @override
  String get askEmptyBody =>
      'تعتمد الإجابات على ملاحظاتك فقط، وتضع روابط للمقاطع التي استخدمتها. إذا لم تحتوِ ملاحظاتك على معلومات كافية، فستُخبرك بدلًا من التخمين.';

  @override
  String get notesSearchLabel => 'البحث في ملاحظاتك';

  @override
  String get notebookTagPickerLabel => 'ابحث عن وسم أو أنشئه';

  @override
  String get notebookTagPickerHint => 'ابحث عن وسم أو أنشئه…';

  @override
  String get designUngrounded =>
      'ملاحظاتك لا تجيب عن هذا. لم يُولَّد أي شيء، لأن الإجابة لم تكن ستأتي منها.';

  @override
  String get designUncited => 'لم تُستشهد بأي ملاحظات في هذه الإجابة.';

  @override
  String get designGroundedCaption => 'استنادًا إلى معلومات في ملاحظاتك.';

  @override
  String get editorNoteNotFoundBody =>
      'هذه الملاحظة ليست في دفتر ملاحظاتك. ربما حُذفت، أو ربما كان الرابط قديمًا.';

  @override
  String get notebookSaveFailedBody =>
      'تعذّر حفظ ملاحظة، لذا تعديلك الأخير موجود على الملاحظة نفسها فقط. افتحها وحاول مرة أخرى.';

  @override
  String get notebookNoTagsYet =>
      'لا توجد وسوم على هذه الملاحظة بعد. اكتب اسمًا في الأعلى لإضافة وسم.';

  @override
  String get notesSearchEmptyBody =>
      'اكتب كلمة أو عبارة. تُرتَّب النتائج حسب الصلة وتفتح الملاحظة التي جاءت منها.';

  @override
  String get notesEmptyBody =>
      'اكتب ملاحظتك الأولى. تبقى على هذا الجهاز وتُفهرَس هنا، فيمكنك البحث عنها بالكلمة المفتاحية أو بتشابه متجهات الكلمات، وطرح أسئلة حولها، مع روابط إلى المقاطع التي استخدمتها الإجابة.';

  @override
  String get settingsDemoAddsSamples => 'يضيف النماذج إلى دفتر ملاحظات فارغ.';

  @override
  String get notebookNoRelatedYet =>
      'لا شيء آخر في دفتر ملاحظاتك قريب من هذه الملاحظة بعد.';

  @override
  String get notebookLookingForRelated => 'جارٍ البحث عن ملاحظات ذات صلة…';

  @override
  String get errorGeneric => 'حدث خطأ ما.';

  @override
  String get errorStorage => 'تعذّرت قراءة ملاحظاتك. أعد تشغيل التطبيق.';

  @override
  String get errorNoteNotFound => 'تلك الملاحظة ليست في دفتر ملاحظاتك.';

  @override
  String get errorNetwork => 'يبدو أنك غير متصل بالإنترنت.';

  @override
  String get errorInvalidKey =>
      'تم رفض مفتاح API هذا. تحقق منه وحاول مرة أخرى.';

  @override
  String get errorRateLimited =>
      'قيّد المزوّد عدد الطلبات. حاول مرة أخرى بعد قليل.';

  @override
  String get errorProvider => 'أعاد مزوّد النموذج ردًا غير صالح.';

  @override
  String get errorEmbeddingMismatch => 'إعادة فهرسة ملاحظاتك لمُضمِّن جديد.';

  @override
  String get errorDemoConflict => 'تعذّرت إضافة الملاحظات النموذجية.';

  @override
  String get errorImagePickCancelled => 'لم تُختر أي صورة.';

  @override
  String get errorUnreadableAttachment => 'تعذّرت قراءة تلك الصورة.';

  @override
  String get errorAttachmentTooLarge => 'تلك الصورة كبيرة جدًا لإرفاقها.';

  @override
  String get errorPhotoPermission =>
      'تعذّر على Synapse فتح صورك. اسمح بالوصول في الإعدادات وحاول مرة أخرى.';

  @override
  String get errorTextRecognition => 'تعذّرت قراءة النص من تلك الصورة.';

  @override
  String get errorNotebookTransfer => 'تعذّرت قراءة ملف دفتر الملاحظات.';

  @override
  String get errorExportFailed => 'فشل التصدير.';

  @override
  String get errorImportFailed => 'فشل الاستيراد.';

  @override
  String get errorExportUnreadable => 'تعذّرت قراءة ذلك الملف.';

  @override
  String get errorClearNotes => 'تعذّر مسح الملاحظات.';

  @override
  String get errorLoadSamples => 'تعذّر تحميل النماذج.';

  @override
  String get errorIndexingFailed => 'فشلت الفهرسة.';

  @override
  String get errorTagsUnreadable => 'تعذّرت قراءة وسومك.';

  @override
  String notesSampleLoaded(int count) {
    return 'حُمّلت $count من الملاحظات النموذجية ليكون هناك ما يمكن البحث فيه. إنها ملاحظات عادية — حرّرها أو احذفها كما تشاء، أو امسحها من الإعدادات.';
  }

  @override
  String notesPendingIndex(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count مقطع لا يزال في انتظار الفهرسة. وهي قابلة للبحث بالكلمات المفتاحية الآن.',
      many:
          '$count مقطعًا لا يزال في انتظار الفهرسة. وهي قابلة للبحث بالكلمات المفتاحية الآن.',
      few:
          '$count مقاطع لا تزال في انتظار الفهرسة. وهي قابلة للبحث بالكلمات المفتاحية الآن.',
      two: 'مقطعان لا يزالان في انتظار الفهرسة. وهما قابلان للبحث بالكلمات المفتاحية الآن.',
      one: 'مقطع واحد لا يزال في انتظار الفهرسة. وهو قابل للبحث بالكلمات المفتاحية الآن.',
      zero: 'لا توجد مقاطع في انتظار الفهرسة.',
    );
    return '$_temp0';
  }

  @override
  String notesNoMatchesBody(String query) {
    return 'لا شيء في ملاحظاتك يطابق “$query”. جرّب كلمات مختلفة، أو عبارة تتذكر أنك كتبتها.';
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
      other: '$count وسم',
      many: '$count وسمًا',
      few: '$count وسوم',
      two: 'وسمان',
      one: 'وسم واحد',
      zero: 'لا وسوم',
    );
    return '$_temp0';
  }

  @override
  String settingsPendingIndexTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع في انتظار الفهرسة',
      many: '$count مقطعًا في انتظار الفهرسة',
      few: '$count مقاطع في انتظار الفهرسة',
      two: 'مقطعان في انتظار الفهرسة',
      one: 'مقطع واحد في انتظار الفهرسة',
      zero: 'لا مقاطع في انتظار الفهرسة',
    );
    return '$_temp0';
  }

  @override
  String notebookCreateTag(String name) {
    return 'إنشاء #$name';
  }

  @override
  String notebookRemoveTag(String name) {
    return 'إزالة #$name';
  }

  @override
  String settingsDeletedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حُذفت $count ملاحظة.',
      many: 'حُذفت $count ملاحظة.',
      few: 'حُذفت $count ملاحظات.',
      two: 'حُذفت ملاحظتان.',
      one: 'حُذفت ملاحظة واحدة.',
      zero: 'لم تُحذف أي ملاحظة.',
    );
    return '$_temp0';
  }

  @override
  String get editorImageUnavailable => 'الصورة غير متاحة';

  @override
  String get editorImageUnreadable => 'تعذّرت قراءة الصورة.';

  @override
  String get editorImageNotShown => 'الصورة غير متاحة: تعذّر عرض هذه الصورة.';

  @override
  String settingsReplyModel(String model, String baseUrl) {
    return 'عند حفظ مفتاح، تُكتب الردود بواسطة $model عبر $baseUrl.';
  }

  @override
  String designCitationLabel(int marker) {
    return 'استشهاد $marker';
  }

  @override
  String get settingsThisFile => 'هذا الملف';

  @override
  String settingsPlanLine(String fileName, String summary) {
    return '$fileName: $summary';
  }

  @override
  String settingsReplaceConflict(String title) {
    return 'استبدال \"$title\" بالنسخة المستوردة';
  }

  @override
  String settingsImagesNamed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يذكر هذا الملف $count صورة ولا يضمّنها.',
      many: 'يذكر هذا الملف $count صورة ولا يضمّنها.',
      few: 'يذكر هذا الملف $count صور ولا يضمّنها.',
      two: 'يذكر هذا الملف صورتين ولا يضمّنهما.',
      one: 'يذكر هذا الملف صورة واحدة ولا يضمّنها.',
      zero: 'لا يذكر هذا الملف أي صورة ولا يضمّنها.',
    );
    return '$_temp0';
  }

  @override
  String settingsUnchangedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملاحظة متطابقة بالفعل وتُترك كما هي.',
      many: '$count ملاحظة متطابقة بالفعل وتُترك كما هي.',
      few: '$count ملاحظات متطابقة بالفعل وتُترك كما هي.',
      two: 'ملاحظتان متطابقتان بالفعل وتُتركان كما هما.',
      one: 'ملاحظة واحدة متطابقة بالفعل وتُترك كما هي.',
      zero: 'لا توجد ملاحظات متطابقة.',
    );
    return '$_temp0';
  }

  @override
  String settingsImportCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملاحظة',
      many: '$count ملاحظة',
      few: '$count ملاحظات',
      two: 'ملاحظتين',
      one: 'ملاحظة واحدة',
      zero: 'لا شيء',
    );
    return 'استيراد $_temp0';
  }

  @override
  String settingsWouldExport(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملاحظة',
      many: '$count ملاحظة',
      few: '$count ملاحظات',
      two: 'ملاحظتين',
      one: 'ملاحظة واحدة',
      zero: 'لا شيء',
    );
    return 'سيؤدي هذا إلى تصدير $_temp0.';
  }

  @override
  String settingsPlanAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ستُضاف $count ملاحظة جديدة.',
      many: 'ستُضاف $count ملاحظة جديدة.',
      few: 'ستُضاف $count ملاحظات جديدة.',
      two: 'ستُضاف ملاحظتان جديدتان.',
      one: 'ستُضاف ملاحظة جديدة واحدة.',
      zero: 'لن تُضاف أي ملاحظة جديدة.',
    );
    return '$_temp0';
  }

  @override
  String settingsPlanUnchanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملاحظة متطابقة بالفعل.',
      many: '$count ملاحظة متطابقة بالفعل.',
      few: '$count ملاحظات متطابقة بالفعل.',
      two: 'ملاحظتان متطابقتان بالفعل.',
      one: 'ملاحظة واحدة متطابقة بالفعل.',
      zero: 'لا توجد ملاحظات متطابقة.',
    );
    return '$_temp0';
  }

  @override
  String settingsPlanConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'توجد $count ملاحظة وتختلف — اختر أدناه.',
      many: 'توجد $count ملاحظة وتختلف — اختر أدناه.',
      few: 'توجد $count ملاحظات وتختلف — اختر أدناه.',
      two: 'توجد ملاحظتان وتختلفان — اختر أدناه.',
      one: 'توجد ملاحظة واحدة وتختلف — اختر أدناه.',
      zero: 'لا توجد ملاحظات متعارضة.',
    );
    return '$_temp0';
  }

  @override
  String get settingsPlanNoNotes => 'هذا الملف لا يحتوي على أي ملاحظات.';

  @override
  String settingsMissingFields(String fields) {
    return 'هذا الملف لا يتضمن: $fields.';
  }

  @override
  String settingsExportedAs(int count, String fileName) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'صُدِّرت $count ملاحظة باسم $fileName.',
      many: 'صُدِّرت $count ملاحظة باسم $fileName.',
      few: 'صُدِّرت $count ملاحظات باسم $fileName.',
      two: 'صُدِّرت ملاحظتان باسم $fileName.',
      one: 'صُدِّرت ملاحظة واحدة باسم $fileName.',
      zero: 'لم تُصدَّر أي ملاحظة.',
    );
    return '$_temp0';
  }

  @override
  String settingsExportedImagesOmitted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تُذكر $count صورة فيه ولا تُضمَّن.',
      many: 'تُذكر $count صورة فيه ولا تُضمَّن.',
      few: 'تُذكر $count صور فيه ولا تُضمَّن.',
      two: 'تُذكر صورتان فيه ولا تُضمَّنان.',
      one: 'تُذكر صورة واحدة فيه ولا تُضمَّن.',
      zero: 'لا تُذكر أي صورة فيه.',
    );
    return '$_temp0';
  }

  @override
  String settingsImportedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'استُوردت $count ملاحظة.',
      many: 'استُوردت $count ملاحظة.',
      few: 'استُوردت $count ملاحظات.',
      two: 'استُوردت ملاحظتان.',
      one: 'استُوردت ملاحظة واحدة.',
      zero: 'لم تُستورد أي ملاحظة.',
    );
    return '$_temp0';
  }

  @override
  String settingsReplacedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'استُبدلت $count ملاحظة.',
      many: 'استُبدلت $count ملاحظة.',
      few: 'استُبدلت $count ملاحظات.',
      two: 'استُبدلت ملاحظتان.',
      one: 'استُبدلت ملاحظة واحدة.',
      zero: 'لم تُستبدل أي ملاحظة.',
    );
    return '$_temp0';
  }

  @override
  String get settingsNothingWritten => 'لم يُكتب أي شيء.';

  @override
  String settingsConflictsKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تُركت $count ملاحظة متعارضة كما هي.',
      many: 'تُركت $count ملاحظة متعارضة كما هي.',
      few: 'تُركت $count ملاحظات متعارضة كما هي.',
      two: 'تُركت ملاحظتان متعارضتان كما هما.',
      one: 'تُركت ملاحظة واحدة متعارضة كما هي.',
      zero: 'لم تُترك أي ملاحظة متعارضة.',
    );
    return '$_temp0';
  }

  @override
  String settingsImagesOmitted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لم تُضمَّن $count صورة في هذا الملف.',
      many: 'لم تُضمَّن $count صورة في هذا الملف.',
      few: 'لم تُضمَّن $count صور في هذا الملف.',
      two: 'لم تُضمَّن صورتان في هذا الملف.',
      one: 'لم تُضمَّن صورة واحدة في هذا الملف.',
      zero: 'لم تُضمَّن أي صورة في هذا الملف.',
    );
    return '$_temp0';
  }

  @override
  String get editorUntitledNote => 'ملاحظة بلا عنوان';

  @override
  String get titleLanguage => 'اللغة';

  @override
  String get settingsLanguage => 'اللغة';

  @override
  String get settingsLanguageSubtitle => 'اللغة التي يتحدثها Synapse.';

  @override
  String languageSystemSubtitle(String language) {
    return 'حسب جهازك: $language';
  }

  @override
  String languageExplanation(int count) {
    return 'يتوفر Synapse بـ$count لغات. تتبع الواجهة وتنسيق الأرقام والتواريخ اللغة التي تختارها.';
  }

  @override
  String get askAskQuestionSeePassagesBehindIts =>
      'اطرح سؤالًا لترى المقاطع التي تستند إليها الإجابة.';

  @override
  String get askNoteUnavailable => 'الملاحظة غير متاحة';

  @override
  String get askThereNoOtherRetrievedPassagesAnswer =>
      'لا توجد مقاطع أخرى مسترجعة لهذه الإجابة.';

  @override
  String get designAddNote => 'إضافة ملاحظة';

  @override
  String get designCited => 'غير مُستشهد به';

  @override
  String get designCitedNote => 'ملاحظة مُستشهد بها';

  @override
  String get designDeselectNote => 'إلغاء تحديد الملاحظة';

  @override
  String get designNewNote => 'ملاحظة جديدة';

  @override
  String get designRetrievedNote => 'ملاحظة مسترجعة';

  @override
  String get designSelectNote => 'تحديد الملاحظة';

  @override
  String get editorBulletedList => 'قائمة نقطية';

  @override
  String get editorEditNote => 'تحرير الملاحظة';

  @override
  String get editorEditingToolbar => 'شريط أدوات التحرير';

  @override
  String get editorNoteCouldSavedTextStillHere =>
      'تعذّر حفظ ملاحظتك. نصك لا يزال هنا — حاول مرة أخرى.';

  @override
  String get editorNumberedList => 'قائمة مرقمة';

  @override
  String get editorPaperColour => 'لون الورق';

  @override
  String get editorReadNote => 'قراءة الملاحظة';

  @override
  String get editorSavedNotebook => 'حُفظت في دفتر ملاحظاتك.';

  @override
  String get notebookDeleteNote => 'حذف هذه الملاحظة؟';

  @override
  String get notebookNearlySameNote => 'مطابقة تقريبًا لهذه الملاحظة';

  @override
  String get notesCloseSearch => 'إغلاق البحث';

  @override
  String get notesDeleteFailed =>
      'تعذّر حذف تلك الملاحظة. ملاحظتك لا تزال هنا.';

  @override
  String get notesDeselectNote => 'إلغاء تحديد الملاحظة';

  @override
  String get notesSelectNote => 'تحديد الملاحظة';

  @override
  String get settingsAskingDeviceFile => 'جارٍ طلب ملف من هذا الجهاز…';

  @override
  String get settingsDeviceWritingReadingSearchingNotes =>
      'على هذا الجهاز. يعمل كتابة ملاحظاتك وقراءتها والبحث فيها من دون شبكة. لا تُرفع ملاحظاتك.';

  @override
  String get settingsHideKey => 'إخفاء المفتاح';

  @override
  String get settingsKeyRemovedAnswersWillExtractedFrom =>
      'أُزيل المفتاح. ستُستخرج الإجابات من ملاحظاتك.';

  @override
  String get settingsKeySavedDevice => 'هناك مفتاح محفوظ على هذا الجهاز.';

  @override
  String get settingsNoKeySavedAnswersExtractedFrom =>
      'لا يوجد مفتاح محفوظ. تُستخرج الإجابات من ملاحظاتك.';

  @override
  String get settingsNothingWaitingIndexed =>
      'لم يكن هناك شيء في انتظار الفهرسة.';

  @override
  String get settingsReadingLastExportSynapseSaved =>
      'جارٍ قراءة آخر تصدير حفظه Synapse…';

  @override
  String get settingsShowKey => 'إظهار المفتاح';

  @override
  String designUngroundedBody(int count, String markers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'جزء من هذه الإجابة يستشهد بـ$count مقطع $markers ليس من الملاحظات التي جرى البحث فيها. اعتبر تلك الادعاءات غير مدعومة.',
      many:
          'جزء من هذه الإجابة يستشهد بـ$count مقطعًا $markers ليس من الملاحظات التي جرى البحث فيها. اعتبر تلك الادعاءات غير مدعومة.',
      few:
          'جزء من هذه الإجابة يستشهد بـ$count مقاطع $markers ليست من الملاحظات التي جرى البحث فيها. اعتبر تلك الادعاءات غير مدعومة.',
      two:
          'جزء من هذه الإجابة يستشهد بمقطعين $markers ليسا من الملاحظات التي جرى البحث فيها. اعتبر تلك الادعاءات غير مدعومة.',
      one:
          'جزء من هذه الإجابة يستشهد بمقطع $markers ليس من الملاحظات التي جرى البحث فيها. اعتبر تلك الادعاءات غير مدعومة.',
      zero:
          'لا تشير هذه الإجابة إلى أي مقطع $markers لم يكن في الملاحظات التي جرى البحث فيها.',
    );
    return '$_temp0';
  }

  @override
  String designViewOtherNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عرض $count ملاحظة مسترجعة أخرى',
      many: 'عرض $count ملاحظة مسترجعة أخرى',
      few: 'عرض $count ملاحظات مسترجعة أخرى',
      two: 'عرض ملاحظتين مسترجعتين أخريين',
      one: 'عرض ملاحظة مسترجعة أخرى واحدة',
      zero: 'عرض الملاحظات المسترجعة الأخرى',
    );
    return '$_temp0';
  }

  @override
  String get askAnswerIncompleteBody =>
      'لم تكتمل الإجابة، لذا لا توجد مقاطع مسترجعة لعرضها.';

  @override
  String get askAllPassagesInSourcesBody =>
      'كل المقاطع المسترجعة المستخدمة في هذه الإجابة معروضة بالفعل في المصادر.';

  @override
  String settingsBrowserStorageBody(String mode) {
    return 'على هذا الجهاز، باستخدام تخزين المتصفح من نوع “$mode”.';
  }

  @override
  String get settingsNothingUploadedBody => 'لا تُرفع ملاحظاتك.';

  @override
  String get editorBold => 'عريض';

  @override
  String get editorHeading => 'عنوان';

  @override
  String get editorChecklist => 'قائمة تحقق';

  @override
  String get designUncitedBody =>
      'هذه الإجابة لا تستشهد بأي مقطع، لذا لا يمكن تتبعها إلى ملاحظة.';

  @override
  String get settingsAppearance => 'المظهر';

  @override
  String get titleHowItWorks => 'كيف يعمل Synapse';

  @override
  String get settingsHowItWorks => 'كيف يعمل Synapse';

  @override
  String get settingsHowItWorksSubtitle =>
      'الكتابة والبحث والسؤال في صفحة واحدة.';

  @override
  String get languageSystemDefault => 'افتراضي النظام';

  @override
  String get askAnswering => 'جارٍ الإجابة';

  @override
  String get askSubmit => 'اسأل';

  @override
  String get askGeneratedWithKey => 'أُنشئ بمفتاح API الخاص بك';

  @override
  String get askExtractedFromNotes => 'مستخرَج من ملاحظاتك';

  @override
  String get notesLibraryTitle => 'مكتبتك';

  @override
  String notesLibraryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملاحظة',
      many: '$count ملاحظة',
      few: '$count ملاحظات',
      two: 'ملاحظتان',
      one: 'ملاحظة واحدة',
      zero: 'لا ملاحظات',
    );
    return '$_temp0';
  }

  @override
  String get notesSearchAction => 'ابحث';

  @override
  String get matchByKeywords => 'وُجد بالكلمات المفتاحية';

  @override
  String get matchByMeaning => 'وُجد بمتجهات الكلمات';

  @override
  String get matchByBoth => 'وُجد بالاثنين';

  @override
  String get matchFallback => 'وُجد';

  @override
  String get howItWorksIntro =>
      'دفتر يبقى على هذا الجهاز، ويمكنه الإجابة عن أسئلة حول ما كتبته.';

  @override
  String get howItWorksWritingTitle => 'الكتابة';

  @override
  String get howItWorksWritingBody =>
      'الملاحظة صفحة. اكتب بحرية؛ تُحفظ أثناء الكتابة على هذا الجهاز.';

  @override
  String get howItWorksFindingTitle => 'البحث';

  @override
  String get howItWorksFindingBody =>
      'البحث يطابق الكلمات التي تكتبها ومعنى ما كتبته في الوقت نفسه. وكل نتيجة تقول أيّهما وجدها.';

  @override
  String get howItWorksAskingTitle => 'السؤال';

  @override
  String get howItWorksAskingBody =>
      'يجيب Ask من ملاحظاتك أنت، ويعرض المقاطع التي استخدمها. وإذا لم تغطِّ ملاحظاتك السؤال، يقول ذلك بدلًا من التخمين.';

  @override
  String get howItWorksTwoWaysTitle => 'طريقتان للإجابة';

  @override
  String get howItWorksTwoWaysBody =>
      'بدون مفتاح API، تُستخرَج الإجابة من ملاحظاتك — نصٌّ مختار مما كتبته. ومع المفتاح، يكتب النموذج الإجابة، مع المصادر نفسها معروضة. المفتاح اختياري.';

  @override
  String get howItWorksDataTitle => 'بياناتك';

  @override
  String get howItWorksDataBody =>
      'لا يوجد حساب، ولا يرفع Synapse دفترك. عند تشغيل توليد الإجابات وحفظ مفتاح، يُرسل سؤالك والمقاطع المختارة إلى Groq. يستخدم التعرف على النص في الصور Google ML Kit، وقد يرسل ML Kit بيانات الاستخدام والأداء إلى Google.';

  @override
  String get howItWorksSeePrivacy => 'أين تُحفظ ملاحظاتك ومفتاحك';

  @override
  String get howItWorksAddKey => 'أضف مفتاح API';

  @override
  String get editorItalic => 'مائل';

  @override
  String get editorCode => 'رمز';

  @override
  String get editorImage => 'صورة';

  @override
  String get editorTags => 'وسوم';

  @override
  String notebookDeleteNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حذف $count ملاحظة؟',
      many: 'حذف $count ملاحظة؟',
      few: 'حذف $count ملاحظات؟',
      two: 'حذف هاتين الملاحظتين؟',
      one: 'حذف هذه الملاحظة؟',
      zero: 'حذف الملاحظات؟',
    );
    return '$_temp0';
  }

  @override
  String notebookDeleteNoteBody(String title) {
    return 'ستُحذف «$title» ومدخلات فهرستها. لا يمكن التراجع عن ذلك.';
  }

  @override
  String notebookDeleteNotesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ستُحذف $count ملاحظة ومدخلات فهرستها. لا يمكن التراجع عن ذلك.',
      many: 'ستُحذف $count ملاحظة ومدخلات فهرستها. لا يمكن التراجع عن ذلك.',
      few: 'ستُحذف $count ملاحظات ومدخلات فهرستها. لا يمكن التراجع عن ذلك.',
      two: 'ستُحذف ملاحظتان ومدخلات فهرستهما. لا يمكن التراجع عن ذلك.',
      one: 'ستُحذف ملاحظة واحدة ومدخلات فهرستها. لا يمكن التراجع عن ذلك.',
      zero: 'لا توجد ملاحظات لحذفها.',
    );
    return '$_temp0';
  }

  @override
  String get designShare => 'مشاركة';

  @override
  String get designThinking => 'يفكّر…';

  @override
  String designCitedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملاحظة مقتبسة',
      many: '$count ملاحظة مقتبسة',
      few: '$count ملاحظات مقتبسة',
      two: 'ملاحظتان مقتبستان',
      one: 'ملاحظة مقتبسة واحدة',
      zero: 'لا ملاحظات مقتبسة',
    );
    return '$_temp0';
  }

  @override
  String designCitedPassages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع',
      many: '$count مقطعًا',
      few: '$count مقاطع',
      two: 'مقطعان',
      one: 'مقطع واحد',
      zero: 'لا مقاطع',
    );
    return '$_temp0';
  }

  @override
  String designImageNotAvailable(String name) {
    return 'الصورة غير متاحة: $name';
  }

  @override
  String editorPaperTone(String name) {
    return 'ورق $name';
  }

  @override
  String settingsDemoLoaded(int notes, int passages) {
    String _temp0 = intl.Intl.pluralLogic(
      notes,
      locale: localeName,
      other: 'حُمّلت $notes ملاحظة نموذجية',
      many: 'حُمّلت $notes ملاحظة نموذجية',
      few: 'حُمّلت $notes ملاحظات نموذجية',
      two: 'حُمّلت ملاحظتان نموذجيتان',
      one: 'حُمّلت ملاحظة نموذجية واحدة',
      zero: 'لم تُحمَّل أي ملاحظة نموذجية',
    );
    String _temp1 = intl.Intl.pluralLogic(
      passages,
      locale: localeName,
      other: 'فُهرس $passages مقطع',
      many: 'فُهرس $passages مقطعًا',
      few: 'فُهرست $passages مقاطع',
      two: 'فُهرس مقطعان',
      one: 'فُهرس مقطع واحد',
      zero: 'لم يُفهرس أي مقطع',
    );
    return '$_temp0 و$_temp1. افتح تبويب السؤال.';
  }

  @override
  String settingsIndexedPassages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فُهرس $count مقطع.',
      many: 'فُهرس $count مقطعًا.',
      few: 'فُهرست $count مقاطع.',
      two: 'فُهرس مقطعان.',
      one: 'فُهرس مقطع واحد.',
      zero: 'لم يُفهرس أي مقطع.',
    );
    return '$_temp0';
  }

  @override
  String settingsIndexedRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بقي $count مقطع.',
      many: 'بقي $count مقطعًا.',
      few: 'بقيت $count مقاطع.',
      two: 'بقي مقطعان.',
      one: 'بقي مقطع واحد.',
      zero: 'لا شيء متبقٍّ.',
    );
    return '$_temp0';
  }

  @override
  String settingsKeySavedModel(String model) {
    return 'حُفظ المفتاح. سيكتب $model الإجابات.';
  }

  @override
  String askSavedDate(String date) {
    return 'حُفظت في $date';
  }
}
