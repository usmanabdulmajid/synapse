// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appName => 'Synapse';

  @override
  String get navNotes => 'ノート';

  @override
  String get navAsk => '質問';

  @override
  String get navSettings => '設定';

  @override
  String get titleNotes => 'ノート';

  @override
  String get titleNote => 'ノート';

  @override
  String get titleRelatedNotes => '関連ノート';

  @override
  String get titleNewNote => '新規ノート';

  @override
  String get titleAsk => '質問';

  @override
  String get titleOtherRetrievedNotes => 'その他の取得ノート';

  @override
  String get titleSettings => '設定';

  @override
  String get titleAnswerGeneration => '回答の生成';

  @override
  String get titleSearchIndexing => '検索とインデックス';

  @override
  String get titleNotebookData => 'ノートブックとデータ';

  @override
  String get titlePrivacyStorage => 'プライバシーと保存';

  @override
  String get titleAdvancedDemo => '詳細設定 / デモ';

  @override
  String get actionRetry => 'もう一度';

  @override
  String get actionDelete => '削除';

  @override
  String notesSelected(int count) {
    return '$count 件を選択中';
  }

  @override
  String get askAddApiKey => 'API キーを追加';

  @override
  String get askAnswerGenerationInactive => '回答生成は有効になっていません';

  @override
  String get askEnableAnswerGeneration => '有効にする';

  @override
  String get askAskNotebook => 'ノートブックに質問';

  @override
  String get askAskNotesQuestion => 'ノートに質問する';

  @override
  String get askBack => '戻る';

  @override
  String get askNoOtherRetrievedNotes => '他に取得したノートはありません';

  @override
  String get askTryAgain => 'もう一度';

  @override
  String get designAnswer => '回答';

  @override
  String get designOpenNote => 'ノートを開く';

  @override
  String get designSources => '出典';

  @override
  String get editorAttachedImage => '添付画像';

  @override
  String get editorCloseImage => '画像を閉じる';

  @override
  String get editorCloseNote => 'ノートを閉じる';

  @override
  String get editorDeleteNote => 'ノートを削除';

  @override
  String get editorLoadingImage => '画像を読み込み中';

  @override
  String get editorMoreNoteActions => 'その他のノート操作';

  @override
  String get editorNoteBody => 'ノート本文';

  @override
  String get editorNoteNotFound => 'ノートが見つかりません';

  @override
  String get editorNoteTitle => 'ノートのタイトル';

  @override
  String get editorOpenedAtCitedPassage => '引用箇所を開きました。';

  @override
  String get editorRemoveImage => '画像を削除';

  @override
  String get editorSeeRelatedNotes => '関連ノートを見る';

  @override
  String get editorSomethingWentWrong => '問題が発生しました';

  @override
  String get editorTitle => 'タイトル';

  @override
  String get editorWriteNote => 'ノートを書く…';

  @override
  String get notebookBack => '戻る';

  @override
  String get notebookCancel => 'キャンセル';

  @override
  String get notebookCloseTagPicker => 'タグ選択を閉じる';

  @override
  String get notebookDelete => '削除';

  @override
  String get notebookTags => 'タグ';

  @override
  String get notesAllNotes => 'すべてのノート';

  @override
  String get notesGot => 'わかりました';

  @override
  String get notesNoMatches => '一致なし';

  @override
  String get notesNoNotesYet => 'ノートはまだありません';

  @override
  String get notesSomethingWentWrong => '問題が発生しました';

  @override
  String get settingsAdvancedDemo => '詳細設定 / デモ';

  @override
  String get settingsAndroidIosKeyKeptPlatforms =>
      'Android と iOS では、キーはプラットフォームのセキュアストレージに保存されます。Android は Keystore、iOS は Keychain です。';

  @override
  String get settingsAnswerGeneration => '回答の生成';

  @override
  String get settingsUseAnswerGeneration => '回答生成を使用する';

  @override
  String get settingsAnswerGenerationOn => 'オン。保存した API キーを使ってモデルが回答を作成します。';

  @override
  String get settingsAnswerGenerationOnNoKey => 'オン。下にキーを保存すると、モデルが回答を作成します。';

  @override
  String get settingsAnswerGenerationOff => 'オフ。キーが保存されていても、回答はノートから抽出されます。';

  @override
  String get settingsAnswerGenerationOnePartCanUse =>
      '回答生成はネットワークを使用できます。キーがなければ、回答はこの端末内で抽出されます。キーを保存して回答生成をオンにすると、質問と回答に使用した抜粋が Groq に送信されます。画像のテキスト認識には Google ML Kit を使用し、ML Kit は使用状況とパフォーマンスのデータを Google に送信する場合があります。';

  @override
  String get settingsApiKey => 'API キー';

  @override
  String get settingsBack => '戻る';

  @override
  String get settingsBackUpRestoreClearNotes => 'ノートのバックアップ、復元、消去。';

  @override
  String get settingsBackupRestore => 'バックアップと復元';

  @override
  String get settingsBrowserGaveNoPersistentStorageSo =>
      'このブラウザでは永続ストレージが使えないため、タブを閉じるとノートは失われます。';

  @override
  String get settingsCancel => 'キャンセル';

  @override
  String get settingsCheckingIndex => 'インデックスを確認中…';

  @override
  String get settingsChooseFileImport => '読み込むファイルを選択';

  @override
  String get settingsChooseHowRepliesAreWritten => '回答の書き方を選択';

  @override
  String get settingsChooseHowSynapseLooks => 'Synapse の外観を選択';

  @override
  String get settingsClearAllNotes => 'すべてのノートを消去';

  @override
  String get settingsConfigureNotebook => 'ノートブックを設定します。';

  @override
  String get settingsDark => 'ダーク';

  @override
  String get settingsDeleteAll => 'すべて削除';

  @override
  String get settingsDeleteEveryNote => 'すべてのノートを削除しますか？';

  @override
  String get settingsDeleteEveryNoteDeviceCannotBe =>
      'この端末のすべてのノートを削除します。元に戻せません。';

  @override
  String get settingsDeletesEveryNoteDeviceReplacesThem =>
      'この端末のすべてのノートを削除し、サンプルノートに置き換えます。元に戻せません。';

  @override
  String get settingsDeletesNotesHereLoadsSamplesInstead =>
      'ここにあるノートを削除し、代わりにサンプルを読み込みます。';

  @override
  String get settingsEmbedAnythingStillWaiting => 'まだ待機中のものをすべて埋め込みます。';

  @override
  String get settingsEveryPassageIndexed => 'すべての抜粋がインデックス済み';

  @override
  String get settingsExportNotebook => 'ノートブックを書き出す';

  @override
  String get settingsImportLastExportInstead => '代わりに最後の書き出しを読み込む';

  @override
  String get settingsIndexNow => '今すぐインデックス';

  @override
  String get settingsIndexStatus => 'インデックスの状態';

  @override
  String get settingsIndexStatusUnavailable => 'インデックスの状態を取得できません';

  @override
  String get settingsIndexing => 'インデックス中';

  @override
  String get settingsKeepEveryNoteSearchableByMeaning =>
      'すべてのノートを単語ベクトル検索の準備状態に保ちます。';

  @override
  String get settingsKeyKeptDevicesSecureStorage =>
      'Android と iOS では、キーはこの端末のセキュアストレージに保存されます。ウェブではセッションストレージに保存され、そのページで動くコードから読めます。タブを閉じると削除されます。';

  @override
  String get settingsKeySentOnlyProviderChooseSaving =>
      'キーは Groq にのみ送信されます。空のキーを保存すると、この端末から削除されます。';

  @override
  String get settingsLight => 'ライト';

  @override
  String get settingsLoadSampleNotes => 'サンプルノートを読み込む';

  @override
  String get settingsManageNotes => 'ノートを管理';

  @override
  String get settingsNewNotesAreSearchableByKeyword =>
      '新しいノートはすぐにキーワードで検索できます。インデックスを加えると、共通する単語を比較する単語ベクトルの順位付けも使います。意味を理解するものではありません。';

  @override
  String get settingsNotebookCanLeaveAsOneFile =>
      'ノートブックは 1 つのファイルとして持ち出し、同じ形で戻せます。ここにあるものはすべてこの端末に残ります。';

  @override
  String get settingsNotebookData => 'ノートブックとデータ';

  @override
  String get settingsNotesAlreadyExistDiffer => 'すでに存在し、内容が異なるノート';

  @override
  String get settingsOnePlainTextFileEveryNote =>
      'すべてのノートをまとめたプレーンテキスト 1 ファイル。画像は名前のみで、含まれません。';

  @override
  String get settingsOpensDevicesOwnFileChooser => 'この端末のファイル選択画面を開きます。';

  @override
  String get settingsPrivacyStorage => 'プライバシーと保存';

  @override
  String get settingsReadFileSynapseSavedMostRecently =>
      'Synapse が最後に保存したファイルを読み込みます。';

  @override
  String get settingsReadingNotes => 'ノートを読み込み中…';

  @override
  String get settingsReadyMadeNotebookTryingApp => 'アプリを試すためのサンプルノートブック。';

  @override
  String get settingsRemovesAllNotesFromDeviceIncluding =>
      'この端末からすべてのノート（サンプルノートを含む）を削除します。元に戻せません。';

  @override
  String get settingsReplaceNotebook => 'ノートブックを置き換えますか？';

  @override
  String get settingsReplaceNotes => 'ノートを置き換える';

  @override
  String get settingsReplaceSampleNotes => 'サンプルノートで置き換える';

  @override
  String get settingsSampleNotes => 'サンプルノート';

  @override
  String get settingsSampleNotesTestingTools => 'サンプルノートとテスト用ツール。';

  @override
  String get settingsSaveKey => 'キーを保存';

  @override
  String get settingsSearchIndexing => '検索とインデックス';

  @override
  String get settingsSearchMatchesWordsMeaning => '検索はキーワードと単語ベクトルの順位を組み合わせます。';

  @override
  String get settingsStoredDeviceOnlyNeverSentAnywhere =>
      'この端末にのみ保存されます。質問したときだけ Groq に送信されます。';

  @override
  String get settingsSynapseAnswersFromNotesNoKey =>
      'Synapse はキーがなくてもノートから回答します。回答はこの端末内で抽出されます。キーを設定すると、モデルが回答を書くようになりますが、その場合もノートだけから組み立てられ、引用も付きます。';

  @override
  String get settingsSynapseLocalFirstNotebookKeptDevice =>
      'Synapse はローカルを優先します。ノートブックはこの端末に置かれます。Synapse のアカウントはなく、Synapse はノートブックをアップロードしません。';

  @override
  String get settingsSystem => 'システム';

  @override
  String get settingsTheyAreAlreadySearchableByKeyword => 'すでにキーワードで検索できます。';

  @override
  String get settingsToolsTestingDemonstrationsTheseActionsChange =>
      'テストとデモ用のツールです。これらの操作はこの端末のノートブックを変更します。';

  @override
  String get settingsVersionImportedOneDiffer => 'お使いのバージョンと読み込んだバージョンは異なります。';

  @override
  String get settingsWebThereNoSecureStorageAvailable =>
      'ウェブではページが使える安全なストレージがありません。キーはセッションストレージに保存され、そのページで動くコードから読めます。タブを閉じると削除されます。ウェブでは制限付きのキーか、キーなしを使ってください。';

  @override
  String get settingsWhereApiKeyLives => 'API キーの保存場所';

  @override
  String get settingsWhereNotesKeyAreKept => 'ノートとキーの保存場所。';

  @override
  String get settingsWhereNotesLive => 'ノートの保存場所';

  @override
  String get shellCancel => 'キャンセル';

  @override
  String get shellDeleteSelectedNotes => '選択したノートを削除';

  @override
  String get askEmptyBody =>
      '回答はあなたのノートだけに基づき、使った抜粋へリンクします。ノートに十分な情報がなければ、推測せずにその旨を伝えます。';

  @override
  String get notesSearchLabel => 'ノートを検索';

  @override
  String get notebookTagPickerLabel => 'タグを検索または作成';

  @override
  String get notebookTagPickerHint => 'タグを検索または作成…';

  @override
  String get designUngrounded =>
      'ノートからはこの質問に答えられません。ノートに基づかない回答になるため、何も生成しませんでした。';

  @override
  String get designUncited => 'この回答はどのノートも引用していません。';

  @override
  String get designGroundedCaption => 'ノートの情報に基づいています。';

  @override
  String get editorNoteNotFoundBody =>
      'このノートはノートブックにありません。削除されたか、リンクが古い可能性があります。';

  @override
  String get notebookSaveFailedBody =>
      'ノートを保存できませんでした。最後の編集はノート内にしか残っていません。開いて、もう一度お試しください。';

  @override
  String get notebookNoTagsYet => 'このノートにはまだタグがありません。上に名前を入力すると追加できます。';

  @override
  String get notesSearchEmptyBody => '単語やフレーズを入力してください。結果は関連度順に並び、元のノートが開きます。';

  @override
  String get notesEmptyBody =>
      '最初のノートを書いてください。この端末に残り、ここで索引付けされるので、キーワードでも単語ベクトルの類似度でも検索できます。答えが使った箇所へのリンク付きで質問もできます。';

  @override
  String get settingsDemoAddsSamples => '空のノートブックにサンプルを追加します。';

  @override
  String get notebookNoRelatedYet => 'このノートに近いものは、まだノートブックにありません。';

  @override
  String get notebookLookingForRelated => '関連ノートを探しています…';

  @override
  String get errorGeneric => '問題が発生しました。';

  @override
  String get errorStorage => 'ノートを読み込めませんでした。アプリを再起動してください。';

  @override
  String get errorNoteNotFound => 'そのノートはノートブックにありません。';

  @override
  String get errorNetwork => 'オフラインのようです。';

  @override
  String get errorInvalidKey => 'その API キーは拒否されました。確認してもう一度お試しください。';

  @override
  String get errorRateLimited => 'プロバイダーのレート制限に達しました。しばらくしてからもう一度お試しください。';

  @override
  String get errorProvider => 'モデルプロバイダーから使用できない応答が返りました。';

  @override
  String get errorEmbeddingMismatch => '新しい埋め込みモデル用に、ノートを再インデックスしています。';

  @override
  String get errorDemoConflict => 'サンプルノートを追加できませんでした。';

  @override
  String get errorImagePickCancelled => '画像が選択されませんでした。';

  @override
  String get errorUnreadableAttachment => 'その画像を読み込めませんでした。';

  @override
  String get errorAttachmentTooLarge => 'その画像は大きすぎて添付できません。';

  @override
  String get errorPhotoPermission =>
      'Synapse が写真を開けませんでした。設定でアクセスを許可して、もう一度お試しください。';

  @override
  String get errorTextRecognition => 'その画像からテキストを読み取れませんでした。';

  @override
  String get errorNotebookTransfer => 'そのノートブックファイルを読み込めませんでした。';

  @override
  String get errorExportFailed => '書き出しに失敗しました。';

  @override
  String get errorImportFailed => '読み込みに失敗しました。';

  @override
  String get errorExportUnreadable => 'そのファイルを読み込めませんでした。';

  @override
  String get errorClearNotes => 'ノートを消去できませんでした。';

  @override
  String get errorLoadSamples => 'サンプルを読み込めませんでした。';

  @override
  String get errorIndexingFailed => 'インデックスに失敗しました。';

  @override
  String get errorTagsUnreadable => 'タグを読み込めませんでした。';

  @override
  String notesSampleLoaded(int count) {
    return '検索できるように、サンプルノートを $count 件読み込みました。通常のノートと同じなので、自由に編集・削除したり、設定から消去したりできます。';
  }

  @override
  String notesPendingIndex(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件の抜粋がまだインデックス待ちです。今はキーワードで検索できます。',
    );
    return '$_temp0';
  }

  @override
  String notesNoMatchesBody(String query) {
    return '「$query」に一致するものはノートにありません。別の言葉や、覚えているフレーズを試してください。';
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
      other: '$count 件のタグ',
    );
    return '$_temp0';
  }

  @override
  String settingsPendingIndexTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件の抜粋がインデックス待ち',
    );
    return '$_temp0';
  }

  @override
  String notebookCreateTag(String name) {
    return '#$name を作成';
  }

  @override
  String notebookRemoveTag(String name) {
    return '#$name を削除';
  }

  @override
  String settingsDeletedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のノートを削除しました。',
    );
    return '$_temp0';
  }

  @override
  String get editorImageUnavailable => '画像を表示できません';

  @override
  String get editorImageUnreadable => '画像を読み込めませんでした。';

  @override
  String get editorImageNotShown => '画像を表示できません：この画像を読み込めませんでした。';

  @override
  String settingsReplyModel(String model, String baseUrl) {
    return 'キーを保存した場合、回答は $baseUrl 経由で $model が生成します。';
  }

  @override
  String designCitationLabel(int marker) {
    return '引用 $marker';
  }

  @override
  String get settingsThisFile => 'このファイル';

  @override
  String settingsPlanLine(String fileName, String summary) {
    return '$fileName：$summary';
  }

  @override
  String settingsReplaceConflict(String title) {
    return '「$title」を読み込んだバージョンで置き換える';
  }

  @override
  String settingsImagesNamed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'このファイルには $count 件の画像の名前が記載されていますが、画像自体は含まれていません。',
    );
    return '$_temp0';
  }

  @override
  String settingsUnchangedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のノートはすでに同じ内容のため、そのままにされます。',
    );
    return '$_temp0';
  }

  @override
  String settingsImportCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のノート',
    );
    return '$_temp0を読み込む';
  }

  @override
  String settingsWouldExport(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のノート',
    );
    return 'この操作で $_temp0を書き出します。';
  }

  @override
  String settingsPlanAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件の新しいノートが追加されます。',
    );
    return '$_temp0';
  }

  @override
  String settingsPlanUnchanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のノートはすでに同じ内容です。',
    );
    return '$_temp0';
  }

  @override
  String settingsPlanConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のノートが存在し、内容が異なります。以下から選択してください。',
    );
    return '$_temp0';
  }

  @override
  String get settingsPlanNoNotes => 'このファイルにはノートが含まれていません。';

  @override
  String settingsMissingFields(String fields) {
    return 'このファイルには次の項目がありません：$fields。';
  }

  @override
  String settingsExportedAs(int count, String fileName) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のノートを $fileName として書き出しました。',
    );
    return '$_temp0';
  }

  @override
  String settingsExportedImagesOmitted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '画像 $count 件が名前のみ記載され、含まれていません。',
    );
    return '$_temp0';
  }

  @override
  String settingsImportedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のノートを読み込みました。',
    );
    return '$_temp0';
  }

  @override
  String settingsReplacedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のノートを置き換えました。',
    );
    return '$_temp0';
  }

  @override
  String get settingsNothingWritten => '何も書き込まれませんでした。';

  @override
  String settingsConflictsKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件の競合するノートはそのままにされました。',
    );
    return '$_temp0';
  }

  @override
  String settingsImagesOmitted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'このファイル内の画像 $count 件は含まれていません。',
    );
    return '$_temp0';
  }

  @override
  String get editorUntitledNote => '無題のノート';

  @override
  String get titleLanguage => '言語';

  @override
  String get settingsLanguage => '言語';

  @override
  String get settingsLanguageSubtitle => 'Synapse が使う言語。';

  @override
  String languageSystemSubtitle(String language) {
    return '端末の設定に従う：$language';
  }

  @override
  String languageExplanation(int count) {
    return 'Synapse は $count 言語で使えます。画面の表示や、数値・日付の書式は、選択した言語に従います。';
  }

  @override
  String get askAskQuestionSeePassagesBehindIts => '質問すると、その回答の根拠となる抜粋を確認できます。';

  @override
  String get askNoteUnavailable => 'ノートを利用できません';

  @override
  String get askThereNoOtherRetrievedPassagesAnswer => 'この回答に使われた他の抜粋はありません。';

  @override
  String get designAddNote => 'ノートを追加';

  @override
  String get designCited => '引用なし';

  @override
  String get designCitedNote => '引用されたノート';

  @override
  String get designDeselectNote => 'ノートの選択を解除';

  @override
  String get designNewNote => '新規ノート';

  @override
  String get designRetrievedNote => '取得したノート';

  @override
  String get designSelectNote => 'ノートを選択';

  @override
  String get editorBulletedList => '箇条書き';

  @override
  String get editorEditNote => 'ノートを編集';

  @override
  String get editorEditingToolbar => '編集ツールバー';

  @override
  String get editorNoteCouldSavedTextStillHere =>
      'ノートを保存できませんでした。入力したテキストはここに残っています。もう一度お試しください。';

  @override
  String get editorNumberedList => '番号付きリスト';

  @override
  String get editorPaperColour => '紙の色';

  @override
  String get editorReadNote => 'ノートを読む';

  @override
  String get editorSavedNotebook => 'ノートブックに保存しました。';

  @override
  String get notebookDeleteNote => 'このノートを削除しますか？';

  @override
  String get notebookNearlySameNote => 'このノートとほぼ同じ';

  @override
  String get notesCloseSearch => '検索を閉じる';

  @override
  String get notesDeleteFailed => 'そのノートを削除できませんでした。ノートは残っています。';

  @override
  String get notesDeselectNote => 'ノートの選択を解除';

  @override
  String get notesSelectNote => 'ノートを選択';

  @override
  String get settingsAskingDeviceFile => 'この端末にファイルを要求しています…';

  @override
  String get settingsDeviceWritingReadingSearchingNotes =>
      'この端末で動きます。ノートの書き込み、読み取り、検索はネットワークなしで動きます。ノートはアップロードされません。';

  @override
  String get settingsHideKey => 'キーを隠す';

  @override
  String get settingsKeyRemovedAnswersWillExtractedFrom =>
      'キーを削除しました。回答はノートから抽出されます。';

  @override
  String get settingsKeySavedDevice => 'キーはこの端末に保存されています。';

  @override
  String get settingsNoKeySavedAnswersExtractedFrom =>
      'キーは保存されていません。回答はノートから抽出されます。';

  @override
  String get settingsNothingWaitingIndexed => 'インデックス待ちのものはありませんでした。';

  @override
  String get settingsReadingLastExportSynapseSaved =>
      'Synapse が最後に保存した書き出しを読み込んでいます…';

  @override
  String get settingsShowKey => 'キーを表示';

  @override
  String designUngroundedBody(int count, String markers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'この回答の一部は、検索したノートになかった抜粋 $markers を引用しています。これらの主張は根拠がないものとして扱ってください。',
    );
    return '$_temp0';
  }

  @override
  String designViewOtherNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '他の取得ノート $count 件を表示',
    );
    return '$_temp0';
  }

  @override
  String get askAnswerIncompleteBody => '回答が途中で終わったため、表示できる取得済みの抜粋はありません。';

  @override
  String get askAllPassagesInSourcesBody =>
      'この回答に使った取得済みの抜粋は、すべて「出典」に表示されています。';

  @override
  String settingsBrowserStorageBody(String mode) {
    return 'この端末内で、ブラウザの「$mode」ストレージを使用しています。';
  }

  @override
  String get settingsNothingUploadedBody => 'ノートはアップロードされません。';

  @override
  String get editorBold => '太字';

  @override
  String get editorHeading => '見出し';

  @override
  String get editorChecklist => 'チェックリスト';

  @override
  String get designUncitedBody => 'この回答はどの抜粋も引用していないため、ノートまでたどることができません。';

  @override
  String get settingsAppearance => '外観';

  @override
  String get titleHowItWorks => 'Synapse のしくみ';

  @override
  String get settingsHowItWorks => 'Synapse のしくみ';

  @override
  String get settingsHowItWorksSubtitle => '書くこと、見つけること、尋ねることを 1 ページで。';

  @override
  String get languageSystemDefault => 'システムの既定';

  @override
  String get askAnswering => '回答中';

  @override
  String get askSubmit => '質問する';

  @override
  String get askGeneratedWithKey => 'API キーで生成';

  @override
  String get askExtractedFromNotes => 'ノートから抽出';

  @override
  String get notesLibraryTitle => 'ライブラリ';

  @override
  String notesLibraryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のノート',
    );
    return '$_temp0';
  }

  @override
  String get notesSearchAction => '検索';

  @override
  String get matchByKeywords => 'キーワードで一致';

  @override
  String get matchByMeaning => '単語ベクトルで一致';

  @override
  String get matchByBoth => '両方で一致';

  @override
  String get matchFallback => '一致';

  @override
  String get howItWorksIntro => 'このデバイスに残るノートブック。書いたことについての質問に答えられます。';

  @override
  String get howItWorksWritingTitle => '書く';

  @override
  String get howItWorksWritingBody =>
      'ノートは 1 ページです。自由に書いてください。書きながらこのデバイスに保存されます。';

  @override
  String get howItWorksFindingTitle => '見つける';

  @override
  String get howItWorksFindingBody =>
      '検索は、入力した言葉と書いた内容の意味を同時に照合します。各結果には、どちらで見つかったかが表示されます。';

  @override
  String get howItWorksAskingTitle => '尋ねる';

  @override
  String get howItWorksAskingBody =>
      'Ask はあなた自身のノートから答え、使った箇所を示します。ノートに答えがない場合は、推測せずにそう伝えます。';

  @override
  String get howItWorksTwoWaysTitle => '2 つの回答方法';

  @override
  String get howItWorksTwoWaysBody =>
      'API キーがない場合、答えはノートから抽出されます。書いた中から選ばれた文章です。キーがある場合、モデルが同じ出典を示しながら答えを書きます。キーは任意です。';

  @override
  String get howItWorksDataTitle => 'あなたのデータ';

  @override
  String get howItWorksDataBody =>
      'アカウントはなく、Synapse はノートブックをアップロードしません。回答生成がオンでキーが保存されている場合、質問と選ばれた抜粋が Groq に送信されます。画像のテキスト認識には Google ML Kit を使用し、ML Kit は使用状況とパフォーマンスのデータを Google に送信する場合があります。';

  @override
  String get howItWorksSeePrivacy => 'ノートとキーの保存場所';

  @override
  String get howItWorksAddKey => 'API キーを追加';

  @override
  String get editorItalic => '斜体';

  @override
  String get editorCode => 'コード';

  @override
  String get editorImage => '画像';

  @override
  String get editorTags => 'タグ';

  @override
  String notebookDeleteNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のノートを削除しますか？',
    );
    return '$_temp0';
  }

  @override
  String notebookDeleteNoteBody(String title) {
    return '「$title」とその索引エントリが削除されます。この操作は取り消せません。';
  }

  @override
  String notebookDeleteNotesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のノートとその索引エントリが削除されます。この操作は取り消せません。',
    );
    return '$_temp0';
  }

  @override
  String get designShare => '共有';

  @override
  String get designThinking => '考え中…';

  @override
  String designCitedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '引用ノート $count 件',
    );
    return '$_temp0';
  }

  @override
  String designCitedPassages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件の抜粋',
    );
    return '$_temp0';
  }

  @override
  String designImageNotAvailable(String name) {
    return '画像を表示できません：$name';
  }

  @override
  String editorPaperTone(String name) {
    return '$name の紙';
  }

  @override
  String settingsDemoLoaded(int notes, int passages) {
    String _temp0 = intl.Intl.pluralLogic(
      notes,
      locale: localeName,
      other: 'サンプルノートを $notes 件読み込み',
    );
    String _temp1 = intl.Intl.pluralLogic(
      passages,
      locale: localeName,
      other: '$passages 件の抜粋を索引付け',
    );
    return '$_temp0、$_temp1しました。質問タブを開いてください。';
  }

  @override
  String settingsIndexedPassages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件の抜粋を索引付けしました。',
    );
    return '$_temp0';
  }

  @override
  String settingsIndexedRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '残り $count 件の抜粋。',
    );
    return '$_temp0';
  }

  @override
  String settingsKeySavedModel(String model) {
    return 'キーを保存しました。回答は $model が作成します。';
  }

  @override
  String askSavedDate(String date) {
    return '$date に保存';
  }
}
