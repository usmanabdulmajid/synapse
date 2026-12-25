// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appName => 'Synapse';

  @override
  String get navNotes => '笔记';

  @override
  String get navAsk => '提问';

  @override
  String get navSettings => '设置';

  @override
  String get titleNotes => '笔记';

  @override
  String get titleNote => '笔记';

  @override
  String get titleRelatedNotes => '相关笔记';

  @override
  String get titleNewNote => '新建笔记';

  @override
  String get titleAsk => '提问';

  @override
  String get titleOtherRetrievedNotes => '其他检索到的笔记';

  @override
  String get titleSettings => '设置';

  @override
  String get titleAnswerGeneration => '回答生成';

  @override
  String get titleSearchIndexing => '搜索与索引';

  @override
  String get titleNotebookData => '笔记本与数据';

  @override
  String get titlePrivacyStorage => '隐私与存储';

  @override
  String get titleAdvancedDemo => '高级 / 演示';

  @override
  String get actionRetry => '重试';

  @override
  String get actionDelete => '删除';

  @override
  String notesSelected(int count) {
    return '已选择 $count 项';
  }

  @override
  String get askAddApiKey => '添加 API 密钥';

  @override
  String get askAnswerGenerationInactive => '答案生成未启用';

  @override
  String get askEnableAnswerGeneration => '启用';

  @override
  String get askAskNotebook => '向你的笔记本提问';

  @override
  String get askAskNotesQuestion => '向你的笔记提个问题';

  @override
  String get askBack => '返回';

  @override
  String get askNoOtherRetrievedNotes => '没有其他检索到的笔记';

  @override
  String get askTryAgain => '重试';

  @override
  String get designAnswer => '回答';

  @override
  String get designOpenNote => '打开笔记';

  @override
  String get designSources => '来源';

  @override
  String get editorAttachedImage => '已附加的图片';

  @override
  String get editorCloseImage => '关闭图片';

  @override
  String get editorCloseNote => '关闭笔记';

  @override
  String get editorDeleteNote => '删除笔记';

  @override
  String get editorLoadingImage => '正在加载图片';

  @override
  String get editorMoreNoteActions => '更多笔记操作';

  @override
  String get editorNoteBody => '笔记正文';

  @override
  String get editorNoteNotFound => '找不到笔记';

  @override
  String get editorNoteTitle => '笔记标题';

  @override
  String get editorOpenedAtCitedPassage => '已打开到引用的段落。';

  @override
  String get editorRemoveImage => '移除图片';

  @override
  String get editorSeeRelatedNotes => '查看相关笔记';

  @override
  String get editorSomethingWentWrong => '出错了';

  @override
  String get editorTitle => '标题';

  @override
  String get editorWriteNote => '写一条笔记…';

  @override
  String get notebookBack => '返回';

  @override
  String get notebookCancel => '取消';

  @override
  String get notebookCloseTagPicker => '关闭标签选择器';

  @override
  String get notebookDelete => '删除';

  @override
  String get notebookTags => '标签';

  @override
  String get notesAllNotes => '全部笔记';

  @override
  String get notesGot => '知道了';

  @override
  String get notesNoMatches => '没有匹配';

  @override
  String get notesNoNotesYet => '还没有笔记';

  @override
  String get notesSomethingWentWrong => '出错了';

  @override
  String get settingsAdvancedDemo => '高级 / 演示';

  @override
  String get settingsAndroidIosKeyKeptPlatforms =>
      '在 Android 和 iOS 上，密钥保存在平台的安全存储中——Android 用 Keystore，iOS 用 Keychain。';

  @override
  String get settingsAnswerGeneration => '回答生成';

  @override
  String get settingsUseAnswerGeneration => '使用答案生成';

  @override
  String get settingsAnswerGenerationOn => '已开启。模型会使用你保存的密钥撰写答案。';

  @override
  String get settingsAnswerGenerationOnNoKey => '已开启。在下方保存密钥，让模型撰写你的答案。';

  @override
  String get settingsAnswerGenerationOff => '已关闭。即使已保存密钥，答案也会从你的笔记中提取。';

  @override
  String get settingsAnswerGenerationOnePartCanUse =>
      '回答生成可以使用网络。没有密钥时，回答在本机提取。保存密钥并开启回答生成后，你的问题和用于回答的段落会发送给 Groq。图片文字识别使用 Google ML Kit，它可能会向 Google 发送使用情况和性能数据。';

  @override
  String get settingsApiKey => 'API 密钥';

  @override
  String get settingsBack => '返回';

  @override
  String get settingsBackUpRestoreClearNotes => '备份、恢复或清空你的笔记。';

  @override
  String get settingsBackupRestore => '备份与恢复';

  @override
  String get settingsBrowserGaveNoPersistentStorageSo =>
      '此浏览器没有提供持久化存储，标签页关闭后笔记会丢失。';

  @override
  String get settingsCancel => '取消';

  @override
  String get settingsCheckingIndex => '正在检查索引…';

  @override
  String get settingsChooseFileImport => '选择要导入的文件';

  @override
  String get settingsChooseHowRepliesAreWritten => '选择回答的撰写方式。';

  @override
  String get settingsChooseHowSynapseLooks => '选择 Synapse 的外观';

  @override
  String get settingsClearAllNotes => '清空所有笔记';

  @override
  String get settingsConfigureNotebook => '设置你的笔记本。';

  @override
  String get settingsDark => '深色';

  @override
  String get settingsDeleteAll => '全部删除';

  @override
  String get settingsDeleteEveryNote => '删除所有笔记？';

  @override
  String get settingsDeleteEveryNoteDeviceCannotBe => '删除本机上的所有笔记。无法撤销。';

  @override
  String get settingsDeletesEveryNoteDeviceReplacesThem =>
      '这会删除本机上的所有笔记，并用示例笔记本替换。无法撤销。';

  @override
  String get settingsDeletesNotesHereLoadsSamplesInstead => '删除这里的笔记，改为载入示例。';

  @override
  String get settingsEmbedAnythingStillWaiting => '为仍在排队的内容生成嵌入。';

  @override
  String get settingsEveryPassageIndexed => '所有段落都已索引';

  @override
  String get settingsExportNotebook => '导出笔记本';

  @override
  String get settingsImportLastExportInstead => '改为导入上次的导出文件';

  @override
  String get settingsIndexNow => '立即索引';

  @override
  String get settingsIndexStatus => '索引状态';

  @override
  String get settingsIndexStatusUnavailable => '索引状态不可用';

  @override
  String get settingsIndexing => '索引中';

  @override
  String get settingsKeepEveryNoteSearchableByMeaning => '让每条笔记都可以按词向量检索。';

  @override
  String get settingsKeyKeptDevicesSecureStorage =>
      '在 Android 和 iOS 上，密钥保存在本机的安全存储中。在网页上，密钥保存在会话存储中，页面上的任何代码都能读取。关闭标签页后密钥会被删除。';

  @override
  String get settingsKeySentOnlyProviderChooseSaving =>
      '密钥只会发送给 Groq。保存空密钥会将其从本机删除。';

  @override
  String get settingsLight => '浅色';

  @override
  String get settingsLoadSampleNotes => '载入示例笔记';

  @override
  String get settingsManageNotes => '管理笔记';

  @override
  String get settingsNewNotesAreSearchableByKeyword =>
      '新笔记立即可按关键词检索。索引会增加词向量排序，用来比较共同的词。它不理解为含义。';

  @override
  String get settingsNotebookCanLeaveAsOneFile =>
      '笔记本可以作为一个文件导出，再以同样的方式导入。这里的一切都留在本机。';

  @override
  String get settingsNotebookData => '笔记本与数据';

  @override
  String get settingsNotesAlreadyExistDiffer => '已存在但内容不同的笔记';

  @override
  String get settingsOnePlainTextFileEveryNote =>
      '一个纯文本文件，包含所有笔记。图片只列名称，不包含内容。';

  @override
  String get settingsOpensDevicesOwnFileChooser => '打开本机自带的文件选择器。';

  @override
  String get settingsPrivacyStorage => '隐私与存储';

  @override
  String get settingsReadFileSynapseSavedMostRecently => '读取 Synapse 最近保存的文件。';

  @override
  String get settingsReadingNotes => '正在读取你的笔记…';

  @override
  String get settingsReadyMadeNotebookTryingApp => '一个现成的笔记本，供你试用应用。';

  @override
  String get settingsRemovesAllNotesFromDeviceIncluding =>
      '这会从本机移除所有笔记，包括示例笔记。无法撤销。';

  @override
  String get settingsReplaceNotebook => '替换你的笔记本？';

  @override
  String get settingsReplaceNotes => '替换笔记';

  @override
  String get settingsReplaceSampleNotes => '用示例笔记替换';

  @override
  String get settingsSampleNotes => '示例笔记';

  @override
  String get settingsSampleNotesTestingTools => '示例笔记和测试工具。';

  @override
  String get settingsSaveKey => '保存密钥';

  @override
  String get settingsSearchIndexing => '搜索与索引';

  @override
  String get settingsSearchMatchesWordsMeaning => '搜索结合关键词排序和词向量排序。';

  @override
  String get settingsStoredDeviceOnlyNeverSentAnywhere =>
      '仅保存在本机。只有你提问时才会发送给 Groq。';

  @override
  String get settingsSynapseAnswersFromNotesNoKey =>
      '无需密钥，Synapse 也能根据你的笔记作答：回答在本机提取。有密钥时，改由模型撰写回答——同样只依据你的笔记，同样标注引用。';

  @override
  String get settingsSynapseLocalFirstNotebookKeptDevice =>
      'Synapse 优先使用本地存储。你的笔记本保存在本机。没有 Synapse 账户，Synapse 不会上传你的笔记本。';

  @override
  String get settingsSystem => '跟随系统';

  @override
  String get settingsTheyAreAlreadySearchableByKeyword => '它们已经可以按关键词检索。';

  @override
  String get settingsToolsTestingDemonstrationsTheseActionsChange =>
      '用于测试和演示的工具。这些操作会更改本机上的笔记本。';

  @override
  String get settingsVersionImportedOneDiffer => '你的版本与导入的版本不同。';

  @override
  String get settingsWebThereNoSecureStorageAvailable =>
      '网页没有可供页面使用的安全存储。密钥保存在会话存储中，页面上的任何代码都能读取。关闭标签页后密钥会被删除。在网页上请使用受限密钥或不使用密钥。';

  @override
  String get settingsWhereApiKeyLives => 'API 密钥的存放位置';

  @override
  String get settingsWhereNotesKeyAreKept => '笔记和密钥的存放位置。';

  @override
  String get settingsWhereNotesLive => '笔记的存放位置';

  @override
  String get shellCancel => '取消';

  @override
  String get shellDeleteSelectedNotes => '删除所选笔记';

  @override
  String get askEmptyBody => '回答只基于你的笔记，并链接到使用的段落。如果笔记中的信息不足，应用会直接说明，而不会猜测。';

  @override
  String get notesSearchLabel => '搜索你的笔记';

  @override
  String get notebookTagPickerLabel => '搜索或创建标签';

  @override
  String get notebookTagPickerHint => '搜索或创建标签…';

  @override
  String get designUngrounded => '你的笔记无法回答这个问题。没有生成任何内容，因为回答不会来自你的笔记。';

  @override
  String get designUncited => '此回答没有引用任何笔记。';

  @override
  String get designGroundedCaption => '基于你笔记中的信息。';

  @override
  String get editorNoteNotFoundBody => '这条笔记不在你的笔记本中。它可能已被删除，或者链接已经失效。';

  @override
  String get notebookSaveFailedBody => '有一条笔记无法保存，因此你最后的编辑只存在于笔记本身。请打开它再试一次。';

  @override
  String get notebookNoTagsYet => '这条笔记还没有标签。在上方输入名称即可添加。';

  @override
  String get notesSearchEmptyBody => '输入一个词或一段话。结果按相关度排序，点击即可打开来源笔记。';

  @override
  String get notesEmptyBody =>
      '写下你的第一条笔记。它留在本机并在这里建立索引，因此你可以按关键词或词向量相似度搜索它，也可以就它提问，并附上答案所用段落的链接。';

  @override
  String get settingsDemoAddsSamples => '将示例添加到空的笔记本中。';

  @override
  String get notebookNoRelatedYet => '你的笔记本里还没有与这条笔记相近的内容。';

  @override
  String get notebookLookingForRelated => '正在查找相关笔记…';

  @override
  String get errorGeneric => '出错了。';

  @override
  String get errorStorage => '无法读取你的笔记。请重启应用。';

  @override
  String get errorNoteNotFound => '你的笔记本里没有这条笔记。';

  @override
  String get errorNetwork => '你似乎处于离线状态。';

  @override
  String get errorInvalidKey => '该 API 密钥被拒绝。请检查后重试。';

  @override
  String get errorRateLimited => '提供商限制了请求频率。请稍后重试。';

  @override
  String get errorProvider => '模型提供商返回了无法使用的回答。';

  @override
  String get errorEmbeddingMismatch => '正在为新嵌入模型重新索引你的笔记。';

  @override
  String get errorDemoConflict => '无法添加示例笔记。';

  @override
  String get errorImagePickCancelled => '没有选择图片。';

  @override
  String get errorUnreadableAttachment => '无法读取这张图片。';

  @override
  String get errorAttachmentTooLarge => '这张图片太大，无法附加。';

  @override
  String get errorPhotoPermission => 'Synapse 无法打开你的照片。请在系统设置中允许访问后重试。';

  @override
  String get errorTextRecognition => '无法从这张图片中读取文字。';

  @override
  String get errorNotebookTransfer => '无法读取这个笔记本文件。';

  @override
  String get errorExportFailed => '导出失败。';

  @override
  String get errorImportFailed => '导入失败。';

  @override
  String get errorExportUnreadable => '无法读取该文件。';

  @override
  String get errorClearNotes => '无法清空笔记。';

  @override
  String get errorLoadSamples => '无法载入示例。';

  @override
  String get errorIndexingFailed => '索引失败。';

  @override
  String get errorTagsUnreadable => '无法读取你的标签。';

  @override
  String notesSampleLoaded(int count) {
    return '已载入 $count 条示例笔记，这样就有内容可以搜索了。它们只是普通笔记——可以随意编辑或删除，也可以在设置中清空。';
  }

  @override
  String notesPendingIndex(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个段落仍待索引。现在可以按关键词检索。',
    );
    return '$_temp0';
  }

  @override
  String notesNoMatchesBody(String query) {
    return '你的笔记中没有与“$query”匹配的内容。换个词试试，或者用你记得写过的某个说法。';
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
      other: '$count 个标签',
    );
    return '$_temp0';
  }

  @override
  String settingsPendingIndexTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个段落仍待索引',
    );
    return '$_temp0';
  }

  @override
  String notebookCreateTag(String name) {
    return '创建 #$name';
  }

  @override
  String notebookRemoveTag(String name) {
    return '移除 #$name';
  }

  @override
  String settingsDeletedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已删除 $count 条笔记。',
    );
    return '$_temp0';
  }

  @override
  String get editorImageUnavailable => '图片不可用';

  @override
  String get editorImageUnreadable => '无法读取这张图片。';

  @override
  String get editorImageNotShown => '图片不可用：无法显示这张图片。';

  @override
  String settingsReplyModel(String model, String baseUrl) {
    return '保存密钥后，回答由 $model 通过 $baseUrl 撰写。';
  }

  @override
  String designCitationLabel(int marker) {
    return '引用 $marker';
  }

  @override
  String get settingsThisFile => '此文件';

  @override
  String settingsPlanLine(String fileName, String summary) {
    return '$fileName：$summary';
  }

  @override
  String settingsReplaceConflict(String title) {
    return '用导入的版本替换“$title”';
  }

  @override
  String settingsImagesNamed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '此文件列出了 $count 张图片，但没有包含它们。',
    );
    return '$_temp0';
  }

  @override
  String settingsUnchangedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条笔记已经相同，保持不动。',
    );
    return '$_temp0';
  }

  @override
  String settingsImportCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条笔记',
    );
    return '导入 $_temp0';
  }

  @override
  String settingsWouldExport(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条笔记',
    );
    return '将导出 $_temp0。';
  }

  @override
  String settingsPlanAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '将添加 $count 条新笔记。',
    );
    return '$_temp0';
  }

  @override
  String settingsPlanUnchanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条笔记已经相同。',
    );
    return '$_temp0';
  }

  @override
  String settingsPlanConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条笔记已存在且内容不同——请在下面选择。',
    );
    return '$_temp0';
  }

  @override
  String get settingsPlanNoNotes => '此文件不含任何笔记。';

  @override
  String settingsMissingFields(String fields) {
    return '此文件缺少：$fields。';
  }

  @override
  String settingsExportedAs(int count, String fileName) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已将 $count 条笔记导出为 $fileName。',
    );
    return '$_temp0';
  }

  @override
  String settingsExportedImagesOmitted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '其中列出了 $count 张图片，但没有包含。',
    );
    return '$_temp0';
  }

  @override
  String settingsImportedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已导入 $count 条笔记。',
    );
    return '$_temp0';
  }

  @override
  String settingsReplacedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已替换 $count 条笔记。',
    );
    return '$_temp0';
  }

  @override
  String get settingsNothingWritten => '没有写入任何内容。';

  @override
  String settingsConflictsKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条冲突笔记保持原样。',
    );
    return '$_temp0';
  }

  @override
  String settingsImagesOmitted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '此文件中有 $count 张图片未包含。',
    );
    return '$_temp0';
  }

  @override
  String get editorUntitledNote => '无标题笔记';

  @override
  String get titleLanguage => '语言';

  @override
  String get settingsLanguage => '语言';

  @override
  String get settingsLanguageSubtitle => 'Synapse 使用的语言。';

  @override
  String languageSystemSubtitle(String language) {
    return '跟随设备：$language';
  }

  @override
  String languageExplanation(int count) {
    return 'Synapse 支持 $count 种语言。界面以及数字和日期的格式都会跟随你选择的语言。';
  }

  @override
  String get askAskQuestionSeePassagesBehindIts => '提出一个问题，即可查看这个回答所依据的段落。';

  @override
  String get askNoteUnavailable => '笔记不可用';

  @override
  String get askThereNoOtherRetrievedPassagesAnswer => '这个回答没有其他检索到的段落。';

  @override
  String get designAddNote => '添加笔记';

  @override
  String get designCited => '未引用';

  @override
  String get designCitedNote => '已引用笔记';

  @override
  String get designDeselectNote => '取消选择笔记';

  @override
  String get designNewNote => '新建笔记';

  @override
  String get designRetrievedNote => '检索到的笔记';

  @override
  String get designSelectNote => '选择笔记';

  @override
  String get editorBulletedList => '项目符号列表';

  @override
  String get editorEditNote => '编辑笔记';

  @override
  String get editorEditingToolbar => '编辑工具栏';

  @override
  String get editorNoteCouldSavedTextStillHere => '你的笔记无法保存。文字仍然在这里——请重试。';

  @override
  String get editorNumberedList => '编号列表';

  @override
  String get editorPaperColour => '纸张颜色';

  @override
  String get editorReadNote => '阅读笔记';

  @override
  String get editorSavedNotebook => '已保存到你的笔记本。';

  @override
  String get notebookDeleteNote => '删除这条笔记？';

  @override
  String get notebookNearlySameNote => '与这条笔记几乎相同';

  @override
  String get notesCloseSearch => '关闭搜索';

  @override
  String get notesDeleteFailed => '无法删除该笔记。你的笔记仍在。';

  @override
  String get notesDeselectNote => '取消选择笔记';

  @override
  String get notesSelectNote => '选择笔记';

  @override
  String get settingsAskingDeviceFile => '正在向本机请求文件…';

  @override
  String get settingsDeviceWritingReadingSearchingNotes =>
      '在本机运行。编写、阅读和搜索笔记不需要网络。笔记不会上传。';

  @override
  String get settingsHideKey => '隐藏密钥';

  @override
  String get settingsKeyRemovedAnswersWillExtractedFrom => '密钥已移除。回答将从你的笔记中提取。';

  @override
  String get settingsKeySavedDevice => '密钥已保存在本机。';

  @override
  String get settingsNoKeySavedAnswersExtractedFrom => '没有保存密钥。回答从你的笔记中提取。';

  @override
  String get settingsNothingWaitingIndexed => '没有等待索引的内容。';

  @override
  String get settingsReadingLastExportSynapseSaved => '正在读取 Synapse 上次保存的导出文件…';

  @override
  String get settingsShowKey => '显示密钥';

  @override
  String designUngroundedBody(int count, String markers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '这个回答的一部分引用了段落 $markers，而这些段落从未出现在检索过的笔记中。请把这些说法视为没有依据。',
    );
    return '$_temp0';
  }

  @override
  String designViewOtherNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '查看另外 $count 条检索到的笔记',
    );
    return '$_temp0';
  }

  @override
  String get askAnswerIncompleteBody => '回答没有完成，因此没有可显示的检索段落。';

  @override
  String get askAllPassagesInSourcesBody => '这个回答用到的所有检索段落都已显示在“来源”中。';

  @override
  String settingsBrowserStorageBody(String mode) {
    return '在本机上，使用浏览器的“$mode”存储。';
  }

  @override
  String get settingsNothingUploadedBody => '笔记不会上传。';

  @override
  String get editorBold => '粗体';

  @override
  String get editorHeading => '标题';

  @override
  String get editorChecklist => '清单';

  @override
  String get designUncitedBody => '这个回答没有引用任何段落，因此无法追溯到某条笔记。';

  @override
  String get settingsAppearance => '外观';

  @override
  String get titleHowItWorks => 'Synapse 如何工作';

  @override
  String get settingsHowItWorks => 'Synapse 如何工作';

  @override
  String get settingsHowItWorksSubtitle => '写作、查找与提问，尽在一页。';

  @override
  String get languageSystemDefault => '系统默认';

  @override
  String get askAnswering => '正在回答';

  @override
  String get askSubmit => '提问';

  @override
  String get askGeneratedWithKey => '使用你的 API 密钥生成';

  @override
  String get askExtractedFromNotes => '摘录自你的笔记';

  @override
  String get notesLibraryTitle => '你的资料库';

  @override
  String notesLibraryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条笔记',
    );
    return '$_temp0';
  }

  @override
  String get notesSearchAction => '搜索';

  @override
  String get matchByKeywords => '按关键词匹配';

  @override
  String get matchByMeaning => '按词向量匹配';

  @override
  String get matchByBoth => '按两者匹配';

  @override
  String get matchFallback => '已匹配';

  @override
  String get howItWorksIntro => '一个留在本设备上的笔记本，可以回答关于你所写内容的问题。';

  @override
  String get howItWorksWritingTitle => '写作';

  @override
  String get howItWorksWritingBody => '一条笔记就是一页。自由书写；内容会随写随存，保存在本设备上。';

  @override
  String get howItWorksFindingTitle => '查找';

  @override
  String get howItWorksFindingBody => '搜索同时匹配你输入的词和你所写内容的含义。每条结果都会说明是哪一种找到了它。';

  @override
  String get howItWorksAskingTitle => '提问';

  @override
  String get howItWorksAskingBody =>
      'Ask 会依据你自己的笔记作答，并显示所用到的段落。如果你的笔记没有涵盖这个问题，它会如实说明，而不是猜测。';

  @override
  String get howItWorksTwoWaysTitle => '两种作答方式';

  @override
  String get howItWorksTwoWaysBody =>
      '没有 API 密钥时，答案从你的笔记中摘取——挑选你写过的文字。有密钥时，由模型撰写答案，并显示相同的来源。密钥是可选的。';

  @override
  String get howItWorksDataTitle => '你的数据';

  @override
  String get howItWorksDataBody =>
      '没有账户，Synapse 不会上传你的笔记本。开启回答生成并保存密钥后，你的问题和选中的段落会发送给 Groq。图片文字识别使用 Google ML Kit，它可能会向 Google 发送使用情况和性能数据。';

  @override
  String get howItWorksSeePrivacy => '你的笔记和密钥保存在哪里';

  @override
  String get howItWorksAddKey => '添加 API 密钥';

  @override
  String get editorItalic => '斜体';

  @override
  String get editorCode => '代码';

  @override
  String get editorImage => '图片';

  @override
  String get editorTags => '标签';

  @override
  String notebookDeleteNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '删除 $count 条笔记？',
    );
    return '$_temp0';
  }

  @override
  String notebookDeleteNoteBody(String title) {
    return '将删除「$title」及其索引条目。此操作无法撤销。';
  }

  @override
  String notebookDeleteNotesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '将删除 $count 条笔记及其索引条目。此操作无法撤销。',
    );
    return '$_temp0';
  }

  @override
  String get designShare => '分享';

  @override
  String get designThinking => '思考中…';

  @override
  String designCitedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条引用笔记',
    );
    return '$_temp0';
  }

  @override
  String designCitedPassages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个段落',
    );
    return '$_temp0';
  }

  @override
  String designImageNotAvailable(String name) {
    return '图片不可用：$name';
  }

  @override
  String editorPaperTone(String name) {
    return '$name纸张';
  }

  @override
  String settingsDemoLoaded(int notes, int passages) {
    String _temp0 = intl.Intl.pluralLogic(
      notes,
      locale: localeName,
      other: '已载入 $notes 条示例笔记',
    );
    String _temp1 = intl.Intl.pluralLogic(
      passages,
      locale: localeName,
      other: '已为 $passages 个段落建立索引',
    );
    return '$_temp0，$_temp1。打开「提问」标签页。';
  }

  @override
  String settingsIndexedPassages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已为 $count 个段落建立索引。',
    );
    return '$_temp0';
  }

  @override
  String settingsIndexedRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '还剩 $count 个段落。',
    );
    return '$_temp0';
  }

  @override
  String settingsKeySavedModel(String model) {
    return '密钥已保存。回答将由 $model 撰写。';
  }

  @override
  String askSavedDate(String date) {
    return '保存于 $date';
  }
}
