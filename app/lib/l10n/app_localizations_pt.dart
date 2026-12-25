// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appName => 'Synapse';

  @override
  String get navNotes => 'Notas';

  @override
  String get navAsk => 'Perguntar';

  @override
  String get navSettings => 'Definições';

  @override
  String get titleNotes => 'Notas';

  @override
  String get titleNote => 'Nota';

  @override
  String get titleRelatedNotes => 'Notas relacionadas';

  @override
  String get titleNewNote => 'Nova nota';

  @override
  String get titleAsk => 'Perguntar';

  @override
  String get titleOtherRetrievedNotes => 'Outras notas encontradas';

  @override
  String get titleSettings => 'Definições';

  @override
  String get titleAnswerGeneration => 'Geração de respostas';

  @override
  String get titleSearchIndexing => 'Pesquisa e indexação';

  @override
  String get titleNotebookData => 'Caderno e dados';

  @override
  String get titlePrivacyStorage => 'Privacidade e armazenamento';

  @override
  String get titleAdvancedDemo => 'Avançado / Demonstração';

  @override
  String get actionRetry => 'Tentar novamente';

  @override
  String get actionDelete => 'Eliminar';

  @override
  String notesSelected(int count) {
    return '$count selecionadas';
  }

  @override
  String get askAddApiKey => 'Adicionar chave API';

  @override
  String get askAnswerGenerationInactive =>
      'A geração de respostas não está ativa';

  @override
  String get askEnableAnswerGeneration => 'Ativar';

  @override
  String get askAskNotebook => 'Pergunte ao seu caderno';

  @override
  String get askAskNotesQuestion => 'Faça uma pergunta às suas notas';

  @override
  String get askBack => 'Voltar';

  @override
  String get askNoOtherRetrievedNotes => 'Nenhuma outra nota encontrada';

  @override
  String get askTryAgain => 'Tentar novamente';

  @override
  String get designAnswer => 'Resposta';

  @override
  String get designOpenNote => 'Abrir nota';

  @override
  String get designSources => 'Fontes';

  @override
  String get editorAttachedImage => 'Imagem anexada';

  @override
  String get editorCloseImage => 'Fechar imagem';

  @override
  String get editorCloseNote => 'Fechar nota';

  @override
  String get editorDeleteNote => 'Eliminar nota';

  @override
  String get editorLoadingImage => 'A carregar imagem';

  @override
  String get editorMoreNoteActions => 'Mais ações da nota';

  @override
  String get editorNoteBody => 'Corpo da nota';

  @override
  String get editorNoteNotFound => 'Nota não encontrada';

  @override
  String get editorNoteTitle => 'Título da nota';

  @override
  String get editorOpenedAtCitedPassage => 'Aberta na passagem citada.';

  @override
  String get editorRemoveImage => 'Remover imagem';

  @override
  String get editorSeeRelatedNotes => 'Ver notas relacionadas';

  @override
  String get editorSomethingWentWrong => 'Ocorreu um erro';

  @override
  String get editorTitle => 'Título';

  @override
  String get editorWriteNote => 'Escreva uma nota…';

  @override
  String get notebookBack => 'Voltar';

  @override
  String get notebookCancel => 'Cancelar';

  @override
  String get notebookCloseTagPicker => 'Fechar o seletor de etiquetas';

  @override
  String get notebookDelete => 'Eliminar';

  @override
  String get notebookTags => 'Etiquetas';

  @override
  String get notesAllNotes => 'Todas as notas';

  @override
  String get notesGot => 'Entendi';

  @override
  String get notesNoMatches => 'Sem resultados';

  @override
  String get notesNoNotesYet => 'Ainda não há notas';

  @override
  String get notesSomethingWentWrong => 'Ocorreu um erro';

  @override
  String get settingsAdvancedDemo => 'Avançado / Demonstração';

  @override
  String get settingsAndroidIosKeyKeptPlatforms =>
      'No Android e no iOS, a chave é guardada no armazenamento seguro da plataforma — no Keystore do Android e no Keychain do iOS.';

  @override
  String get settingsAnswerGeneration => 'Geração de respostas';

  @override
  String get settingsUseAnswerGeneration => 'Usar a geração de respostas';

  @override
  String get settingsAnswerGenerationOn =>
      'Ativada. Um modelo escreve as respostas com a sua chave guardada.';

  @override
  String get settingsAnswerGenerationOnNoKey =>
      'Ativada. Guarde uma chave abaixo para que um modelo escreva as suas respostas.';

  @override
  String get settingsAnswerGenerationOff =>
      'Desativada. As respostas são extraídas das suas notas, mesmo quando há uma chave guardada.';

  @override
  String get settingsAnswerGenerationOnePartCanUse =>
      'A geração de respostas pode usar a rede. Sem chave, as respostas são extraídas neste dispositivo. Com uma chave guardada e a geração ativada, a sua pergunta e as passagens usadas para responder são enviadas para a Groq. O reconhecimento de texto em imagens usa o Google ML Kit, que pode enviar dados de utilização e desempenho para a Google.';

  @override
  String get settingsApiKey => 'Chave API';

  @override
  String get settingsBack => 'Voltar';

  @override
  String get settingsBackUpRestoreClearNotes =>
      'Faça cópia de segurança, restaure ou limpe as suas notas.';

  @override
  String get settingsBackupRestore => 'Cópia de segurança e restauro';

  @override
  String get settingsBrowserGaveNoPersistentStorageSo =>
      'Este navegador não disponibilizou armazenamento persistente, por isso as notas perdem-se quando o separador fechar.';

  @override
  String get settingsCancel => 'Cancelar';

  @override
  String get settingsCheckingIndex => 'A verificar o índice…';

  @override
  String get settingsChooseFileImport => 'Escolha um ficheiro para importar';

  @override
  String get settingsChooseHowRepliesAreWritten =>
      'Escolha como as respostas são escritas.';

  @override
  String get settingsChooseHowSynapseLooks => 'Escolha o aspeto do Synapse';

  @override
  String get settingsClearAllNotes => 'Limpar todas as notas';

  @override
  String get settingsConfigureNotebook => 'Configure o seu caderno.';

  @override
  String get settingsDark => 'Escuro';

  @override
  String get settingsDeleteAll => 'Eliminar tudo';

  @override
  String get settingsDeleteEveryNote => 'Eliminar todas as notas?';

  @override
  String get settingsDeleteEveryNoteDeviceCannotBe =>
      'Elimina todas as notas neste dispositivo. Não é possível anular.';

  @override
  String get settingsDeletesEveryNoteDeviceReplacesThem =>
      'Isto elimina todas as notas neste dispositivo e substitui-as pelo caderno de exemplo. Não é possível anular.';

  @override
  String get settingsDeletesNotesHereLoadsSamplesInstead =>
      'Elimina as notas daqui e carrega os exemplos em vez delas.';

  @override
  String get settingsEmbedAnythingStillWaiting =>
      'Indexe tudo o que ainda está à espera.';

  @override
  String get settingsEveryPassageIndexed =>
      'Todas as passagens estão indexadas';

  @override
  String get settingsExportNotebook => 'Exportar caderno';

  @override
  String get settingsImportLastExportInstead => 'Importar a última exportação';

  @override
  String get settingsIndexNow => 'Indexar agora';

  @override
  String get settingsIndexStatus => 'Estado da indexação';

  @override
  String get settingsIndexStatusUnavailable =>
      'Estado da indexação indisponível';

  @override
  String get settingsIndexing => 'A indexar';

  @override
  String get settingsKeepEveryNoteSearchableByMeaning =>
      'Mantenha todas as notas prontas para a pesquisa por vetores de palavras.';

  @override
  String get settingsKeyKeptDevicesSecureStorage =>
      'No Android e no iOS, a chave é guardada no armazenamento seguro deste dispositivo. Na web, fica no armazenamento de sessão e pode ser lida por qualquer código da página. É removida quando o separador fecha.';

  @override
  String get settingsKeySentOnlyProviderChooseSaving =>
      'A chave só é enviada para a Groq. Guardar uma chave vazia remove-a deste dispositivo.';

  @override
  String get settingsLight => 'Claro';

  @override
  String get settingsLoadSampleNotes => 'Carregar notas de exemplo';

  @override
  String get settingsManageNotes => 'Gerir notas';

  @override
  String get settingsNewNotesAreSearchableByKeyword =>
      'As notas novas ficam logo pesquisáveis por palavra-chave. A indexação acrescenta uma ordenação por vetores de palavras que compara palavras em comum. Não compreende o significado.';

  @override
  String get settingsNotebookCanLeaveAsOneFile =>
      'O seu caderno pode sair como um único ficheiro e voltar da mesma forma. Tudo aqui fica neste dispositivo.';

  @override
  String get settingsNotebookData => 'Caderno e dados';

  @override
  String get settingsNotesAlreadyExistDiffer =>
      'Notas que já existem e são diferentes';

  @override
  String get settingsOnePlainTextFileEveryNote =>
      'Um ficheiro de texto simples com todas as notas. As imagens são nomeadas, não incluídas.';

  @override
  String get settingsOpensDevicesOwnFileChooser =>
      'Abre o seletor de ficheiros deste dispositivo.';

  @override
  String get settingsPrivacyStorage => 'Privacidade e armazenamento';

  @override
  String get settingsReadFileSynapseSavedMostRecently =>
      'Lê o ficheiro que o Synapse guardou mais recentemente.';

  @override
  String get settingsReadingNotes => 'A ler as suas notas…';

  @override
  String get settingsReadyMadeNotebookTryingApp =>
      'Um caderno já pronto para experimentar a aplicação.';

  @override
  String get settingsRemovesAllNotesFromDeviceIncluding =>
      'Isto remove todas as notas deste dispositivo, incluindo quaisquer notas de exemplo. Não é possível anular.';

  @override
  String get settingsReplaceNotebook => 'Substituir o seu caderno?';

  @override
  String get settingsReplaceNotes => 'Substituir notas';

  @override
  String get settingsReplaceSampleNotes => 'Substituir por notas de exemplo';

  @override
  String get settingsSampleNotes => 'Notas de exemplo';

  @override
  String get settingsSampleNotesTestingTools =>
      'Notas de exemplo e ferramentas de teste.';

  @override
  String get settingsSaveKey => 'Guardar chave';

  @override
  String get settingsSearchIndexing => 'Pesquisa e indexação';

  @override
  String get settingsSearchMatchesWordsMeaning =>
      'A pesquisa combina ordenações por palavra-chave e por vetores de palavras.';

  @override
  String get settingsStoredDeviceOnlyNeverSentAnywhere =>
      'Guardada apenas neste dispositivo. Só é enviada para a Groq quando coloca uma pergunta.';

  @override
  String get settingsSynapseAnswersFromNotesNoKey =>
      'O Synapse responde a partir das suas notas sem qualquer chave: a resposta é extraída neste dispositivo. Uma chave permite que um modelo escreva a resposta — ainda construída apenas a partir das suas notas, e ainda com citações.';

  @override
  String get settingsSynapseLocalFirstNotebookKeptDevice =>
      'O Synapse dá prioridade ao armazenamento local. O seu caderno fica neste dispositivo. Não há conta Synapse e o Synapse não envia o seu caderno.';

  @override
  String get settingsSystem => 'Sistema';

  @override
  String get settingsTheyAreAlreadySearchableByKeyword =>
      'Já são pesquisáveis por palavra-chave.';

  @override
  String get settingsToolsTestingDemonstrationsTheseActionsChange =>
      'Ferramentas para testes e demonstrações. Estas ações alteram o caderno neste dispositivo.';

  @override
  String get settingsVersionImportedOneDiffer =>
      'A sua versão e a importada são diferentes.';

  @override
  String get settingsWebThereNoSecureStorageAvailable =>
      'Na web não existe armazenamento seguro disponível para uma página. A chave fica no armazenamento de sessão e pode ser lida por qualquer código da página. É removida quando o separador fecha. Use uma chave restrita, ou nenhuma, na web.';

  @override
  String get settingsWhereApiKeyLives => 'Onde fica a sua chave API';

  @override
  String get settingsWhereNotesKeyAreKept =>
      'Onde são guardadas as suas notas e a sua chave.';

  @override
  String get settingsWhereNotesLive => 'Onde ficam as suas notas';

  @override
  String get shellCancel => 'Cancelar';

  @override
  String get shellDeleteSelectedNotes => 'Eliminar notas selecionadas';

  @override
  String get askEmptyBody =>
      'As respostas baseiam-se apenas nas suas notas e ligam aos excertos usados. Se as suas notas não contiverem informação suficiente, ser-lhe-á dito em vez de ser dada uma suposição.';

  @override
  String get notesSearchLabel => 'Pesquisar nas suas notas';

  @override
  String get notebookTagPickerLabel => 'Pesquisar ou criar uma etiqueta';

  @override
  String get notebookTagPickerHint => 'Pesquisar ou criar uma etiqueta…';

  @override
  String get designUngrounded =>
      'As suas notas não respondem a isto. Não foi gerado nada, porque a resposta não viria delas.';

  @override
  String get designUncited => 'Nenhuma nota foi citada nesta resposta.';

  @override
  String get designGroundedCaption => 'Com base na informação das suas notas.';

  @override
  String get editorNoteNotFoundBody =>
      'Esta nota não está no seu caderno. Pode ter sido eliminada ou a ligação pode estar desatualizada.';

  @override
  String get notebookSaveFailedBody =>
      'Não foi possível guardar uma nota, por isso a sua última edição só está na própria nota. Abra-a e tente novamente.';

  @override
  String get notebookNoTagsYet =>
      'Ainda não há etiquetas nesta nota. Escreva um nome acima para adicionar uma.';

  @override
  String get notesSearchEmptyBody =>
      'Escreva uma palavra ou uma frase. Os resultados são ordenados por relevância e abrem a nota de onde vêm.';

  @override
  String get notesEmptyBody =>
      'Escreva a sua primeira nota. Fica neste dispositivo e é indexada aqui, por isso pode pesquisá-la por palavra-chave ou por semelhança de vetores de palavras e fazer perguntas sobre ela, com ligações aos excertos que uma resposta usou.';

  @override
  String get settingsDemoAddsSamples =>
      'Adiciona os exemplos a um caderno vazio.';

  @override
  String get notebookNoRelatedYet =>
      'Ainda não há mais nada no seu caderno parecido com esta nota.';

  @override
  String get notebookLookingForRelated => 'A procurar notas relacionadas…';

  @override
  String get errorGeneric => 'Ocorreu um erro.';

  @override
  String get errorStorage =>
      'Não foi possível ler as suas notas. Reinicie a aplicação.';

  @override
  String get errorNoteNotFound => 'Essa nota não está no seu caderno.';

  @override
  String get errorNetwork => 'Parece estar sem ligação.';

  @override
  String get errorInvalidKey =>
      'A chave API foi rejeitada. Verifique-a e tente novamente.';

  @override
  String get errorRateLimited =>
      'O fornecedor limitou os pedidos. Tente novamente dentro de momentos.';

  @override
  String get errorProvider =>
      'O fornecedor de modelos devolveu uma resposta inválida.';

  @override
  String get errorEmbeddingMismatch =>
      'A reindexar as suas notas para um novo modelo de incorporação.';

  @override
  String get errorDemoConflict =>
      'Não foi possível adicionar as notas de exemplo.';

  @override
  String get errorImagePickCancelled => 'Nenhuma imagem foi escolhida.';

  @override
  String get errorUnreadableAttachment => 'Não foi possível ler essa imagem.';

  @override
  String get errorAttachmentTooLarge =>
      'Essa imagem é demasiado grande para anexar.';

  @override
  String get errorPhotoPermission =>
      'O Synapse não conseguiu abrir as suas fotografias. Permita o acesso nas Definições e tente novamente.';

  @override
  String get errorTextRecognition =>
      'Não foi possível reconhecer texto nessa imagem.';

  @override
  String get errorNotebookTransfer =>
      'Não foi possível ler esse ficheiro de caderno.';

  @override
  String get errorExportFailed => 'A exportação falhou.';

  @override
  String get errorImportFailed => 'A importação falhou.';

  @override
  String get errorExportUnreadable => 'Não foi possível ler esse ficheiro.';

  @override
  String get errorClearNotes => 'Não foi possível limpar as notas.';

  @override
  String get errorLoadSamples => 'Não foi possível carregar os exemplos.';

  @override
  String get errorIndexingFailed => 'A indexação falhou.';

  @override
  String get errorTagsUnreadable => 'Não foi possível ler as suas etiquetas.';

  @override
  String notesSampleLoaded(int count) {
    return 'Carregámos $count notas de exemplo para haver algo para pesquisar. São notas normais — edite-as ou elimine-as à vontade, ou limpe-as nas Definições.';
  }

  @override
  String notesPendingIndex(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count passagens ainda por indexar. Já são pesquisáveis por palavra-chave.',
      one: '1 passagem ainda por indexar. Já é pesquisável por palavra-chave.',
    );
    return '$_temp0';
  }

  @override
  String notesNoMatchesBody(String query) {
    return 'Nada nas suas notas corresponde a “$query”. Tente outras palavras, ou uma frase de que se lembre de ter escrito.';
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
      other: '$count etiquetas',
      one: '1 etiqueta',
    );
    return '$_temp0';
  }

  @override
  String settingsPendingIndexTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passagens por indexar',
      one: '1 passagem por indexar',
    );
    return '$_temp0';
  }

  @override
  String notebookCreateTag(String name) {
    return 'Criar #$name';
  }

  @override
  String notebookRemoveTag(String name) {
    return 'Remover #$name';
  }

  @override
  String settingsDeletedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eliminámos $count notas.',
      one: 'Eliminámos 1 nota.',
    );
    return '$_temp0';
  }

  @override
  String get editorImageUnavailable => 'Imagem indisponível';

  @override
  String get editorImageUnreadable => 'Não foi possível ler a imagem.';

  @override
  String get editorImageNotShown =>
      'Imagem indisponível: não foi possível mostrar esta imagem.';

  @override
  String settingsReplyModel(String model, String baseUrl) {
    return 'Com uma chave guardada, as respostas são escritas por $model através de $baseUrl.';
  }

  @override
  String designCitationLabel(int marker) {
    return 'Citação $marker';
  }

  @override
  String get settingsThisFile => 'Este ficheiro';

  @override
  String settingsPlanLine(String fileName, String summary) {
    return '$fileName: $summary';
  }

  @override
  String settingsReplaceConflict(String title) {
    return 'Substituir “$title” pela versão importada';
  }

  @override
  String settingsImagesNamed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Este ficheiro nomeia $count imagens e não as inclui.',
      one: 'Este ficheiro nomeia 1 imagem e não a inclui.',
    );
    return '$_temp0';
  }

  @override
  String settingsUnchangedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas já estão iguais e ficam como estão.',
      one: '1 nota já está igual e fica como está.',
    );
    return '$_temp0';
  }

  @override
  String settingsImportCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas',
      one: '1 nota',
    );
    return 'Importar $_temp0';
  }

  @override
  String settingsWouldExport(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas',
      one: '1 nota',
    );
    return 'Isto exportaria $_temp0.';
  }

  @override
  String settingsPlanAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count novas notas seriam adicionadas.',
      one: '1 nova nota seria adicionada.',
    );
    return '$_temp0';
  }

  @override
  String settingsPlanUnchanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas já estão iguais.',
      one: '1 nota já está igual.',
    );
    return '$_temp0';
  }

  @override
  String settingsPlanConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas existem e são diferentes — escolha abaixo.',
      one: '1 nota existe e é diferente — escolha abaixo.',
    );
    return '$_temp0';
  }

  @override
  String get settingsPlanNoNotes => 'Este ficheiro não contém notas.';

  @override
  String settingsMissingFields(String fields) {
    return 'Este ficheiro não contém: $fields.';
  }

  @override
  String settingsExportedAs(int count, String fileName) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Exportámos $count notas como $fileName.',
      one: 'Exportámos 1 nota como $fileName.',
    );
    return '$_temp0';
  }

  @override
  String settingsExportedImagesOmitted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count imagens são nomeadas no ficheiro mas não estão incluídas.',
      one: '1 imagem é nomeada no ficheiro mas não está incluída.',
    );
    return '$_temp0';
  }

  @override
  String settingsImportedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importámos $count notas.',
      one: 'Importámos 1 nota.',
    );
    return '$_temp0';
  }

  @override
  String settingsReplacedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Substituímos $count notas.',
      one: 'Substituímos 1 nota.',
    );
    return '$_temp0';
  }

  @override
  String get settingsNothingWritten => 'Nada foi escrito.';

  @override
  String settingsConflictsKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas em conflito ficaram como estavam.',
      one: '1 nota em conflito ficou como estava.',
    );
    return '$_temp0';
  }

  @override
  String settingsImagesOmitted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count imagens deste ficheiro não foram incluídas.',
      one: '1 imagem deste ficheiro não foi incluída.',
    );
    return '$_temp0';
  }

  @override
  String get editorUntitledNote => 'Nota sem título';

  @override
  String get titleLanguage => 'Idioma';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get settingsLanguageSubtitle => 'O idioma em que o Synapse fala.';

  @override
  String languageSystemSubtitle(String language) {
    return 'Segue o seu dispositivo: $language';
  }

  @override
  String languageExplanation(int count) {
    return 'O Synapse está disponível em $count idiomas. A interface, e a formatação de números e datas, seguem o idioma que escolher.';
  }

  @override
  String get askAskQuestionSeePassagesBehindIts =>
      'Faça uma pergunta para ver as passagens que sustentam a resposta.';

  @override
  String get askNoteUnavailable => 'Nota indisponível';

  @override
  String get askThereNoOtherRetrievedPassagesAnswer =>
      'Não há outras passagens encontradas para esta resposta.';

  @override
  String get designAddNote => 'Adicionar nota';

  @override
  String get designCited => 'Não citada';

  @override
  String get designCitedNote => 'Nota citada';

  @override
  String get designDeselectNote => 'Desselecionar nota';

  @override
  String get designNewNote => 'Nova nota';

  @override
  String get designRetrievedNote => 'Nota encontrada';

  @override
  String get designSelectNote => 'Selecionar nota';

  @override
  String get editorBulletedList => 'Lista com marcas';

  @override
  String get editorEditNote => 'Editar nota';

  @override
  String get editorEditingToolbar => 'Barra de ferramentas de edição';

  @override
  String get editorNoteCouldSavedTextStillHere =>
      'Não foi possível guardar a sua nota. O seu texto continua aqui — tente novamente.';

  @override
  String get editorNumberedList => 'Lista numerada';

  @override
  String get editorPaperColour => 'Cor do papel';

  @override
  String get editorReadNote => 'Ler nota';

  @override
  String get editorSavedNotebook => 'Guardada no seu caderno.';

  @override
  String get notebookDeleteNote => 'Eliminar esta nota?';

  @override
  String get notebookNearlySameNote => 'Quase igual a esta nota';

  @override
  String get notesCloseSearch => 'Fechar pesquisa';

  @override
  String get notesDeleteFailed =>
      'Não foi possível apagar essa nota. A sua nota continua aqui.';

  @override
  String get notesDeselectNote => 'Desselecionar nota';

  @override
  String get notesSelectNote => 'Selecionar nota';

  @override
  String get settingsAskingDeviceFile =>
      'A pedir um ficheiro a este dispositivo…';

  @override
  String get settingsDeviceWritingReadingSearchingNotes =>
      'Neste dispositivo. Escrever, ler e pesquisar as suas notas funciona sem rede. As suas notas não são enviadas.';

  @override
  String get settingsHideKey => 'Ocultar chave';

  @override
  String get settingsKeyRemovedAnswersWillExtractedFrom =>
      'Chave removida. As respostas serão extraídas das suas notas.';

  @override
  String get settingsKeySavedDevice =>
      'Há uma chave guardada neste dispositivo.';

  @override
  String get settingsNoKeySavedAnswersExtractedFrom =>
      'Nenhuma chave guardada. As respostas são extraídas das suas notas.';

  @override
  String get settingsNothingWaitingIndexed =>
      'Não havia nada à espera de ser indexado.';

  @override
  String get settingsReadingLastExportSynapseSaved =>
      'A ler a última exportação que o Synapse guardou…';

  @override
  String get settingsShowKey => 'Mostrar chave';

  @override
  String designUngroundedBody(int count, String markers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Parte desta resposta cita passagens $markers que nunca estiveram nas notas pesquisadas. Considere essas afirmações como não sustentadas.',
      one:
          'Parte desta resposta cita uma passagem $markers que nunca esteve nas notas pesquisadas. Considere essas afirmações como não sustentadas.',
    );
    return '$_temp0';
  }

  @override
  String designViewOtherNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ver $count outras notas encontradas',
      one: 'Ver 1 outra nota encontrada',
    );
    return '$_temp0';
  }

  @override
  String get askAnswerIncompleteBody =>
      'A resposta não terminou, por isso não há passagens encontradas para mostrar.';

  @override
  String get askAllPassagesInSourcesBody =>
      'Todas as passagens encontradas usadas nesta resposta já estão em Fontes.';

  @override
  String settingsBrowserStorageBody(String mode) {
    return 'Neste dispositivo, com o armazenamento “$mode” do navegador.';
  }

  @override
  String get settingsNothingUploadedBody => 'As suas notas não são enviadas.';

  @override
  String get editorBold => 'Negrito';

  @override
  String get editorHeading => 'Título';

  @override
  String get editorChecklist => 'Lista de verificação';

  @override
  String get designUncitedBody =>
      'Esta resposta não cita nenhuma passagem, por isso não é possível rastreá-la até uma nota.';

  @override
  String get settingsAppearance => 'Aspeto';

  @override
  String get titleHowItWorks => 'Como funciona o Synapse';

  @override
  String get settingsHowItWorks => 'Como funciona o Synapse';

  @override
  String get settingsHowItWorksSubtitle =>
      'Escrever, encontrar e perguntar, numa página.';

  @override
  String get languageSystemDefault => 'Predefinição do sistema';

  @override
  String get askAnswering => 'A responder';

  @override
  String get askSubmit => 'Perguntar';

  @override
  String get askGeneratedWithKey => 'Gerado com a sua chave de API';

  @override
  String get askExtractedFromNotes => 'Extraído das suas notas';

  @override
  String get notesLibraryTitle => 'A sua biblioteca';

  @override
  String notesLibraryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas',
      one: '1 nota',
    );
    return '$_temp0';
  }

  @override
  String get notesSearchAction => 'Pesquisar';

  @override
  String get matchByKeywords => 'Encontrado por palavras-chave';

  @override
  String get matchByMeaning => 'Encontrado por vetores de palavras';

  @override
  String get matchByBoth => 'Encontrado por ambos';

  @override
  String get matchFallback => 'Encontrado';

  @override
  String get howItWorksIntro =>
      'Um caderno que fica neste dispositivo e pode responder a perguntas sobre o que escreveu.';

  @override
  String get howItWorksWritingTitle => 'Escrever';

  @override
  String get howItWorksWritingBody =>
      'Uma nota é uma página. Escreva à vontade; é guardada à medida que escreve, neste dispositivo.';

  @override
  String get howItWorksFindingTitle => 'Encontrar';

  @override
  String get howItWorksFindingBody =>
      'A pesquisa cruza as palavras que escreve com o sentido do que escreveu, ao mesmo tempo. Cada resultado indica qual delas o encontrou.';

  @override
  String get howItWorksAskingTitle => 'Perguntar';

  @override
  String get howItWorksAskingBody =>
      'O Ask responde a partir das suas próprias notas e mostra os excertos que usou. Se as notas não cobrirem a pergunta, diz-o em vez de adivinhar.';

  @override
  String get howItWorksTwoWaysTitle => 'Duas formas de responder';

  @override
  String get howItWorksTwoWaysBody =>
      'Sem chave de API, a resposta é extraída das suas notas — texto escolhido do que escreveu. Com uma chave, um modelo escreve a resposta, com as mesmas fontes apresentadas. A chave é opcional.';

  @override
  String get howItWorksDataTitle => 'Os seus dados';

  @override
  String get howItWorksDataBody =>
      'Não há conta e o Synapse não envia o seu caderno. Com a geração ativada e uma chave guardada, a sua pergunta e as passagens selecionadas são enviadas para a Groq. O reconhecimento de texto em imagens usa o Google ML Kit, que pode enviar à Google dados de utilização e desempenho.';

  @override
  String get howItWorksSeePrivacy => 'Onde ficam as suas notas e a sua chave';

  @override
  String get howItWorksAddKey => 'Adicionar uma chave de API';

  @override
  String get editorItalic => 'Itálico';

  @override
  String get editorCode => 'Código';

  @override
  String get editorImage => 'Imagem';

  @override
  String get editorTags => 'Etiquetas';

  @override
  String notebookDeleteNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eliminar $count notas?',
      one: 'Eliminar esta nota?',
    );
    return '$_temp0';
  }

  @override
  String notebookDeleteNoteBody(String title) {
    return '«$title» e as suas entradas de índice serão eliminadas. Isto não pode ser anulado.';
  }

  @override
  String notebookDeleteNotesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count notas e as suas entradas de índice serão eliminadas. Isto não pode ser anulado.',
      one: '1 nota e as suas entradas de índice serão eliminadas. Isto não pode ser anulado.',
    );
    return '$_temp0';
  }

  @override
  String get designShare => 'Partilhar';

  @override
  String get designThinking => 'A pensar…';

  @override
  String designCitedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas citadas',
      one: '1 nota citada',
    );
    return '$_temp0';
  }

  @override
  String designCitedPassages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count excertos',
      one: '1 excerto',
    );
    return '$_temp0';
  }

  @override
  String designImageNotAvailable(String name) {
    return 'Imagem indisponível: $name';
  }

  @override
  String editorPaperTone(String name) {
    return 'Papel $name';
  }

  @override
  String settingsDemoLoaded(int notes, int passages) {
    String _temp0 = intl.Intl.pluralLogic(
      notes,
      locale: localeName,
      other: '$notes notas de exemplo carregadas',
      one: '1 nota de exemplo carregada',
    );
    String _temp1 = intl.Intl.pluralLogic(
      passages,
      locale: localeName,
      other: '$passages excertos indexados',
      one: '1 excerto indexado',
    );
    return '$_temp0 e $_temp1. Abra o separador Perguntar.';
  }

  @override
  String settingsIndexedPassages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count excertos indexados.',
      one: '1 excerto indexado.',
    );
    return '$_temp0';
  }

  @override
  String settingsIndexedRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count excertos restantes.',
      one: '1 excerto restante.',
    );
    return '$_temp0';
  }

  @override
  String settingsKeySavedModel(String model) {
    return 'Chave guardada. As respostas serão escritas por $model.';
  }

  @override
  String askSavedDate(String date) {
    return 'Guardada a $date';
  }
}
