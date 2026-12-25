// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appName => 'Synapse';

  @override
  String get navNotes => 'Notas';

  @override
  String get navAsk => 'Preguntar';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get titleNotes => 'Notas';

  @override
  String get titleNote => 'Nota';

  @override
  String get titleRelatedNotes => 'Notas relacionadas';

  @override
  String get titleNewNote => 'Nueva nota';

  @override
  String get titleAsk => 'Preguntar';

  @override
  String get titleOtherRetrievedNotes => 'Otras notas recuperadas';

  @override
  String get titleSettings => 'Ajustes';

  @override
  String get titleAnswerGeneration => 'Generación de respuestas';

  @override
  String get titleSearchIndexing => 'Búsqueda e indexación';

  @override
  String get titleNotebookData => 'Cuaderno y datos';

  @override
  String get titlePrivacyStorage => 'Privacidad y almacenamiento';

  @override
  String get titleAdvancedDemo => 'Avanzado / Demo';

  @override
  String get actionRetry => 'Reintentar';

  @override
  String get actionDelete => 'Eliminar';

  @override
  String notesSelected(int count) {
    return 'Selección: $count';
  }

  @override
  String get askAddApiKey => 'Añadir clave de API';

  @override
  String get askAnswerGenerationInactive =>
      'La generación de respuestas no está activa';

  @override
  String get askEnableAnswerGeneration => 'Activar';

  @override
  String get askAskNotebook => 'Pregunta a tu cuaderno';

  @override
  String get askAskNotesQuestion => 'Hazle una pregunta a tus notas';

  @override
  String get askBack => 'Atrás';

  @override
  String get askNoOtherRetrievedNotes => 'No hay otras notas recuperadas';

  @override
  String get askTryAgain => 'Reintentar';

  @override
  String get designAnswer => 'Respuesta';

  @override
  String get designOpenNote => 'Abrir nota';

  @override
  String get designSources => 'Fuentes';

  @override
  String get editorAttachedImage => 'Imagen adjunta';

  @override
  String get editorCloseImage => 'Cerrar imagen';

  @override
  String get editorCloseNote => 'Cerrar nota';

  @override
  String get editorDeleteNote => 'Eliminar nota';

  @override
  String get editorLoadingImage => 'Cargando imagen';

  @override
  String get editorMoreNoteActions => 'Más acciones de la nota';

  @override
  String get editorNoteBody => 'Cuerpo de la nota';

  @override
  String get editorNoteNotFound => 'Nota no encontrada';

  @override
  String get editorNoteTitle => 'Título de la nota';

  @override
  String get editorOpenedAtCitedPassage => 'Abierta en el pasaje citado.';

  @override
  String get editorRemoveImage => 'Quitar imagen';

  @override
  String get editorSeeRelatedNotes => 'Ver notas relacionadas';

  @override
  String get editorSomethingWentWrong => 'Algo ha salido mal';

  @override
  String get editorTitle => 'Título';

  @override
  String get editorWriteNote => 'Escribe una nota…';

  @override
  String get notebookBack => 'Atrás';

  @override
  String get notebookCancel => 'Cancelar';

  @override
  String get notebookCloseTagPicker => 'Cerrar el selector de etiquetas';

  @override
  String get notebookDelete => 'Eliminar';

  @override
  String get notebookTags => 'Etiquetas';

  @override
  String get notesAllNotes => 'Todas las notas';

  @override
  String get notesGot => 'Entendido';

  @override
  String get notesNoMatches => 'Sin resultados';

  @override
  String get notesNoNotesYet => 'Aún no hay notas';

  @override
  String get notesSomethingWentWrong => 'Algo ha salido mal';

  @override
  String get settingsAdvancedDemo => 'Avanzado / Demo';

  @override
  String get settingsAndroidIosKeyKeptPlatforms =>
      'En Android e iOS, la clave se guarda en el almacenamiento seguro de la plataforma —el Keystore en Android y el Keychain en iOS—.';

  @override
  String get settingsAnswerGeneration => 'Generación de respuestas';

  @override
  String get settingsUseAnswerGeneration => 'Usar la generación de respuestas';

  @override
  String get settingsAnswerGenerationOn =>
      'Activada. Un modelo redacta las respuestas con tu clave guardada.';

  @override
  String get settingsAnswerGenerationOnNoKey =>
      'Activada. Guarda una clave abajo para que un modelo redacte tus respuestas.';

  @override
  String get settingsAnswerGenerationOff =>
      'Desactivada. Las respuestas se extraen de tus notas, aunque haya una clave guardada.';

  @override
  String get settingsAnswerGenerationOnePartCanUse =>
      'La generación de respuestas puede usar la red. Sin clave, las respuestas se extraen en este dispositivo. Con una clave guardada y la generación activada, tu pregunta y los pasajes usados para responder se envían a Groq. El reconocimiento de texto en imágenes usa Google ML Kit, que puede enviar a Google datos de uso y rendimiento.';

  @override
  String get settingsApiKey => 'Clave de API';

  @override
  String get settingsBack => 'Atrás';

  @override
  String get settingsBackUpRestoreClearNotes =>
      'Haz una copia de seguridad de tus notas, restáuralas o bórralas.';

  @override
  String get settingsBackupRestore => 'Copia de seguridad y restauración';

  @override
  String get settingsBrowserGaveNoPersistentStorageSo =>
      'Este navegador no ofrece almacenamiento persistente, así que las notas se perderán al cerrar la pestaña.';

  @override
  String get settingsCancel => 'Cancelar';

  @override
  String get settingsCheckingIndex => 'Comprobando el índice…';

  @override
  String get settingsChooseFileImport => 'Elige un archivo para importar';

  @override
  String get settingsChooseHowRepliesAreWritten =>
      'Elige cómo se escriben las respuestas.';

  @override
  String get settingsChooseHowSynapseLooks => 'Elige el aspecto de Synapse';

  @override
  String get settingsClearAllNotes => 'Eliminar todas las notas';

  @override
  String get settingsConfigureNotebook => 'Configura tu cuaderno.';

  @override
  String get settingsDark => 'Oscuro';

  @override
  String get settingsDeleteAll => 'Eliminar todo';

  @override
  String get settingsDeleteEveryNote => '¿Eliminar todas las notas?';

  @override
  String get settingsDeleteEveryNoteDeviceCannotBe =>
      'Elimina todas las notas de este dispositivo. No se puede deshacer.';

  @override
  String get settingsDeletesEveryNoteDeviceReplacesThem =>
      'Esto elimina todas las notas de este dispositivo y las sustituye por el cuaderno de ejemplo. No se puede deshacer.';

  @override
  String get settingsDeletesNotesHereLoadsSamplesInstead =>
      'Elimina las notas que hay aquí y carga en su lugar las de ejemplo.';

  @override
  String get settingsEmbedAnythingStillWaiting =>
      'Indexa lo que aún está pendiente.';

  @override
  String get settingsEveryPassageIndexed => 'Todos los pasajes están indexados';

  @override
  String get settingsExportNotebook => 'Exportar cuaderno';

  @override
  String get settingsImportLastExportInstead =>
      'Importar la última exportación en su lugar';

  @override
  String get settingsIndexNow => 'Indexar ahora';

  @override
  String get settingsIndexStatus => 'Estado de la indexación';

  @override
  String get settingsIndexStatusUnavailable =>
      'Estado de la indexación no disponible';

  @override
  String get settingsIndexing => 'Indexando';

  @override
  String get settingsKeepEveryNoteSearchableByMeaning =>
      'Mantén todas las notas listas para la búsqueda por vectores de palabras.';

  @override
  String get settingsKeyKeptDevicesSecureStorage =>
      'En Android e iOS, la clave se guarda en el almacenamiento seguro de este dispositivo. En la web se guarda en el almacenamiento de sesión y cualquier código de la página puede leerla. Se elimina al cerrar la pestaña.';

  @override
  String get settingsKeySentOnlyProviderChooseSaving =>
      'La clave solo se envía a Groq. Guardar una clave vacía la elimina de este dispositivo.';

  @override
  String get settingsLight => 'Claro';

  @override
  String get settingsLoadSampleNotes => 'Cargar notas de ejemplo';

  @override
  String get settingsManageNotes => 'Gestionar notas';

  @override
  String get settingsNewNotesAreSearchableByKeyword =>
      'Las notas nuevas se pueden buscar por palabra clave de inmediato. La indexación añade una clasificación por vectores de palabras que compara palabras compartidas. No entiende el significado.';

  @override
  String get settingsNotebookCanLeaveAsOneFile =>
      'Tu cuaderno puede salir como un solo archivo y volver del mismo modo. Todo lo de aquí se queda en este dispositivo.';

  @override
  String get settingsNotebookData => 'Cuaderno y datos';

  @override
  String get settingsNotesAlreadyExistDiffer =>
      'Notas que ya existen y son distintas';

  @override
  String get settingsOnePlainTextFileEveryNote =>
      'Un archivo de texto plano con todas las notas. Las imágenes se nombran, pero no se incluyen.';

  @override
  String get settingsOpensDevicesOwnFileChooser =>
      'Abre el selector de archivos de este dispositivo.';

  @override
  String get settingsPrivacyStorage => 'Privacidad y almacenamiento';

  @override
  String get settingsReadFileSynapseSavedMostRecently =>
      'Lee el archivo que Synapse guardó más recientemente.';

  @override
  String get settingsReadingNotes => 'Leyendo tus notas…';

  @override
  String get settingsReadyMadeNotebookTryingApp =>
      'Un cuaderno ya preparado para probar la app.';

  @override
  String get settingsRemovesAllNotesFromDeviceIncluding =>
      'Esto elimina todas las notas de este dispositivo, incluidas las de ejemplo. No se puede deshacer.';

  @override
  String get settingsReplaceNotebook => '¿Sustituir tu cuaderno?';

  @override
  String get settingsReplaceNotes => 'Sustituir notas';

  @override
  String get settingsReplaceSampleNotes => 'Sustituir por notas de ejemplo';

  @override
  String get settingsSampleNotes => 'Notas de ejemplo';

  @override
  String get settingsSampleNotesTestingTools =>
      'Notas de ejemplo y herramientas de prueba.';

  @override
  String get settingsSaveKey => 'Guardar clave';

  @override
  String get settingsSearchIndexing => 'Búsqueda e indexación';

  @override
  String get settingsSearchMatchesWordsMeaning =>
      'La búsqueda combina clasificaciones por palabra clave y por vectores de palabras.';

  @override
  String get settingsStoredDeviceOnlyNeverSentAnywhere =>
      'Guardada solo en este dispositivo. Solo se envía a Groq cuando haces una pregunta.';

  @override
  String get settingsSynapseAnswersFromNotesNoKey =>
      'Synapse responde a partir de tus notas sin necesidad de clave: la respuesta se extrae en este dispositivo. Con una clave, la escribe un modelo, también solo a partir de tus notas y también con citas.';

  @override
  String get settingsSynapseLocalFirstNotebookKeptDevice =>
      'Synapse prioriza lo local. Tu cuaderno se guarda en este dispositivo. No hay cuenta de Synapse y Synapse no sube tu cuaderno.';

  @override
  String get settingsSystem => 'Sistema';

  @override
  String get settingsTheyAreAlreadySearchableByKeyword =>
      'Ya se pueden buscar por palabra clave.';

  @override
  String get settingsToolsTestingDemonstrationsTheseActionsChange =>
      'Herramientas de prueba y demostración. Estas acciones modifican el cuaderno de este dispositivo.';

  @override
  String get settingsVersionImportedOneDiffer =>
      'Tu versión y la importada son distintas.';

  @override
  String get settingsWebThereNoSecureStorageAvailable =>
      'En la web no hay almacenamiento seguro para una página. La clave se guarda en el almacenamiento de sesión y cualquier código de la página puede leerla. Se elimina al cerrar la pestaña. Usa una clave restringida, o ninguna, en la web.';

  @override
  String get settingsWhereApiKeyLives => 'Dónde vive tu clave de API';

  @override
  String get settingsWhereNotesKeyAreKept =>
      'Dónde se guardan tus notas y tu clave.';

  @override
  String get settingsWhereNotesLive => 'Dónde viven tus notas';

  @override
  String get shellCancel => 'Cancelar';

  @override
  String get shellDeleteSelectedNotes => 'Eliminar notas seleccionadas';

  @override
  String get askEmptyBody =>
      'Las respuestas se basan solo en tus notas y enlazan los pasajes que usaron. Si tus notas no contienen suficiente información, se te dirá en lugar de darte una suposición.';

  @override
  String get notesSearchLabel => 'Buscar en tus notas';

  @override
  String get notebookTagPickerLabel => 'Buscar o crear una etiqueta';

  @override
  String get notebookTagPickerHint => 'Busca o crea una etiqueta…';

  @override
  String get designUngrounded =>
      'Tus notas no responden a esto. No se ha generado nada, porque la respuesta no habría salido de ellas.';

  @override
  String get designUncited => 'Esta respuesta no cita ninguna nota.';

  @override
  String get designGroundedCaption => 'Basada en la información de tus notas.';

  @override
  String get editorNoteNotFoundBody =>
      'Esta nota no está en tu cuaderno. Puede que se haya eliminado o que el enlace esté desactualizado.';

  @override
  String get notebookSaveFailedBody =>
      'No se ha podido guardar una nota, así que tu última edición solo está en la propia nota. Ábrela y vuelve a intentarlo.';

  @override
  String get notebookNoTagsYet =>
      'Esta nota aún no tiene etiquetas. Escribe un nombre arriba para añadir una.';

  @override
  String get notesSearchEmptyBody =>
      'Escribe una palabra o una frase. Los resultados se ordenan por relevancia y abren la nota de la que proceden.';

  @override
  String get notesEmptyBody =>
      'Escribe tu primera nota. Se queda en este dispositivo y se indexa aquí, así que puedes buscarla por palabra clave o por similitud de vectores de palabras y hacerle preguntas, con enlaces a los pasajes que usó una respuesta.';

  @override
  String get settingsDemoAddsSamples =>
      'Añade las notas de ejemplo a un cuaderno vacío.';

  @override
  String get notebookNoRelatedYet =>
      'Todavía no hay nada en tu cuaderno que se acerque a esta nota.';

  @override
  String get notebookLookingForRelated => 'Buscando notas relacionadas…';

  @override
  String get errorGeneric => 'Algo ha salido mal.';

  @override
  String get errorStorage =>
      'No se han podido leer tus notas. Reinicia la app.';

  @override
  String get errorNoteNotFound => 'Esa nota no está en tu cuaderno.';

  @override
  String get errorNetwork => 'Parece que no tienes conexión.';

  @override
  String get errorInvalidKey =>
      'Esa clave de API no se ha aceptado. Revísala y vuelve a intentarlo.';

  @override
  String get errorRateLimited =>
      'El proveedor ha limitado la frecuencia de las peticiones. Vuelve a intentarlo en un momento.';

  @override
  String get errorProvider =>
      'El proveedor del modelo ha devuelto una respuesta inservible.';

  @override
  String get errorEmbeddingMismatch =>
      'Reindexando tus notas para la nueva búsqueda por significado.';

  @override
  String get errorDemoConflict =>
      'No se han podido añadir las notas de ejemplo.';

  @override
  String get errorImagePickCancelled => 'No se ha elegido ninguna imagen.';

  @override
  String get errorUnreadableAttachment => 'No se ha podido leer esa imagen.';

  @override
  String get errorAttachmentTooLarge =>
      'Esa imagen es demasiado grande para adjuntarla.';

  @override
  String get errorPhotoPermission =>
      'Synapse no ha podido abrir tus fotos. Permite el acceso en Ajustes y vuelve a intentarlo.';

  @override
  String get errorTextRecognition =>
      'No se ha podido leer el texto de esa imagen.';

  @override
  String get errorNotebookTransfer =>
      'No se ha podido leer ese archivo de cuaderno.';

  @override
  String get errorExportFailed => 'La exportación ha fallado.';

  @override
  String get errorImportFailed => 'La importación ha fallado.';

  @override
  String get errorExportUnreadable => 'No se ha podido leer ese archivo.';

  @override
  String get errorClearNotes => 'No se han podido eliminar las notas.';

  @override
  String get errorLoadSamples =>
      'No se han podido cargar las notas de ejemplo.';

  @override
  String get errorIndexingFailed => 'La indexación ha fallado.';

  @override
  String get errorTagsUnreadable => 'No se han podido leer tus etiquetas.';

  @override
  String notesSampleLoaded(int count) {
    return 'Se han cargado $count notas de ejemplo para que haya algo que buscar. Son notas normales: edítalas o elimínalas cuando quieras, o bórralas desde Ajustes.';
  }

  @override
  String notesPendingIndex(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count pasajes aún por indexar. Ya se pueden buscar por palabra clave.',
      one: '1 pasaje aún por indexar. Ya se puede buscar por palabra clave.',
    );
    return '$_temp0';
  }

  @override
  String notesNoMatchesBody(String query) {
    return 'Nada de tus notas coincide con “$query”. Prueba con otras palabras o con una frase que recuerdes haber escrito.';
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
      other: '$count pasajes por indexar',
      one: '1 pasaje por indexar',
    );
    return '$_temp0';
  }

  @override
  String notebookCreateTag(String name) {
    return 'Crear #$name';
  }

  @override
  String notebookRemoveTag(String name) {
    return 'Quitar #$name';
  }

  @override
  String settingsDeletedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se han eliminado $count notas.',
      one: 'Se ha eliminado 1 nota.',
    );
    return '$_temp0';
  }

  @override
  String get editorImageUnavailable => 'Imagen no disponible';

  @override
  String get editorImageUnreadable => 'No se ha podido leer la imagen.';

  @override
  String get editorImageNotShown =>
      'Imagen no disponible: no se ha podido mostrar esta imagen.';

  @override
  String settingsReplyModel(String model, String baseUrl) {
    return 'Con una clave guardada, las respuestas las escribe $model a través de $baseUrl.';
  }

  @override
  String designCitationLabel(int marker) {
    return 'Cita $marker';
  }

  @override
  String get settingsThisFile => 'Este archivo';

  @override
  String settingsPlanLine(String fileName, String summary) {
    return '$fileName: $summary';
  }

  @override
  String settingsReplaceConflict(String title) {
    return 'Sustituir “$title” por la versión importada';
  }

  @override
  String settingsImagesNamed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Este archivo nombra $count imágenes y no las incluye.',
      one: 'Este archivo nombra 1 imagen y no la incluye.',
    );
    return '$_temp0';
  }

  @override
  String settingsUnchangedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas ya son iguales y se dejan como están.',
      one: '1 nota ya es igual y se deja como está.',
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
    return 'Esto exportaría $_temp0.';
  }

  @override
  String settingsPlanAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se añadirían $count notas nuevas.',
      one: 'Se añadiría 1 nota nueva.',
    );
    return '$_temp0';
  }

  @override
  String settingsPlanUnchanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas ya son iguales.',
      one: '1 nota ya es igual.',
    );
    return '$_temp0';
  }

  @override
  String settingsPlanConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas ya existen y son distintas: elige abajo.',
      one: '1 nota ya existe y es distinta: elige abajo.',
    );
    return '$_temp0';
  }

  @override
  String get settingsPlanNoNotes => 'Este archivo no contiene notas.';

  @override
  String settingsMissingFields(String fields) {
    return 'A este archivo le faltan estos campos: $fields.';
  }

  @override
  String settingsExportedAs(int count, String fileName) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se han exportado $count notas como $fileName.',
      one: 'Se ha exportado 1 nota como $fileName.',
    );
    return '$_temp0';
  }

  @override
  String settingsExportedImagesOmitted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se nombran $count imágenes, pero no se incluyen.',
      one: 'Se nombra 1 imagen, pero no se incluye.',
    );
    return '$_temp0';
  }

  @override
  String settingsImportedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se han importado $count notas.',
      one: 'Se ha importado 1 nota.',
    );
    return '$_temp0';
  }

  @override
  String settingsReplacedNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se han sustituido $count notas.',
      one: 'Se ha sustituido 1 nota.',
    );
    return '$_temp0';
  }

  @override
  String get settingsNothingWritten => 'No se ha escrito nada.';

  @override
  String settingsConflictsKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas en conflicto se han dejado como estaban.',
      one: '1 nota en conflicto se ha dejado como estaba.',
    );
    return '$_temp0';
  }

  @override
  String settingsImagesOmitted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count imágenes de este archivo no se han incluido.',
      one: '1 imagen de este archivo no se ha incluido.',
    );
    return '$_temp0';
  }

  @override
  String get editorUntitledNote => 'Nota sin título';

  @override
  String get titleLanguage => 'Idioma';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get settingsLanguageSubtitle => 'El idioma que habla Synapse.';

  @override
  String languageSystemSubtitle(String language) {
    return 'El idioma de tu dispositivo: $language';
  }

  @override
  String languageExplanation(int count) {
    return 'Synapse está disponible en $count idiomas. La interfaz y el formato de los números y las fechas siguen el idioma que elijas.';
  }

  @override
  String get askAskQuestionSeePassagesBehindIts =>
      'Haz una pregunta para ver los pasajes que hay detrás de la respuesta.';

  @override
  String get askNoteUnavailable => 'Nota no disponible';

  @override
  String get askThereNoOtherRetrievedPassagesAnswer =>
      'No hay otros pasajes recuperados para esta respuesta.';

  @override
  String get designAddNote => 'Añadir nota';

  @override
  String get designCited => 'Sin cita';

  @override
  String get designCitedNote => 'Nota citada';

  @override
  String get designDeselectNote => 'Deseleccionar nota';

  @override
  String get designNewNote => 'Nueva nota';

  @override
  String get designRetrievedNote => 'Nota recuperada';

  @override
  String get designSelectNote => 'Seleccionar nota';

  @override
  String get editorBulletedList => 'Lista con viñetas';

  @override
  String get editorEditNote => 'Editar nota';

  @override
  String get editorEditingToolbar => 'Barra de edición';

  @override
  String get editorNoteCouldSavedTextStillHere =>
      'No se ha podido guardar tu nota. Tu texto sigue aquí: vuelve a intentarlo.';

  @override
  String get editorNumberedList => 'Lista numerada';

  @override
  String get editorPaperColour => 'Color del papel';

  @override
  String get editorReadNote => 'Leer nota';

  @override
  String get editorSavedNotebook => 'Guardada en tu cuaderno.';

  @override
  String get notebookDeleteNote => '¿Eliminar esta nota?';

  @override
  String get notebookNearlySameNote => 'Casi igual que esta nota';

  @override
  String get notesCloseSearch => 'Cerrar la búsqueda';

  @override
  String get notesDeleteFailed =>
      'No se pudo borrar esa nota. Tu nota sigue aquí.';

  @override
  String get notesDeselectNote => 'Deseleccionar nota';

  @override
  String get notesSelectNote => 'Seleccionar nota';

  @override
  String get settingsAskingDeviceFile =>
      'Pidiendo un archivo a este dispositivo…';

  @override
  String get settingsDeviceWritingReadingSearchingNotes =>
      'En este dispositivo. Escribir, leer y buscar tus notas funciona sin red. Tus notas no se suben.';

  @override
  String get settingsHideKey => 'Ocultar clave';

  @override
  String get settingsKeyRemovedAnswersWillExtractedFrom =>
      'Clave eliminada. Las respuestas se extraerán de tus notas.';

  @override
  String get settingsKeySavedDevice =>
      'Hay una clave guardada en este dispositivo.';

  @override
  String get settingsNoKeySavedAnswersExtractedFrom =>
      'No hay ninguna clave guardada. Las respuestas se extraen de tus notas.';

  @override
  String get settingsNothingWaitingIndexed =>
      'No había nada pendiente de indexar.';

  @override
  String get settingsReadingLastExportSynapseSaved =>
      'Leyendo la última exportación que guardó Synapse…';

  @override
  String get settingsShowKey => 'Mostrar clave';

  @override
  String designUngroundedBody(int count, String markers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Parte de esta respuesta cita pasajes $markers que no estaban en ninguna de las notas consultadas. Trata esas afirmaciones como no respaldadas.',
      one:
          'Parte de esta respuesta cita un pasaje $markers que no estaba en ninguna de las notas consultadas. Trata esas afirmaciones como no respaldadas.',
    );
    return '$_temp0';
  }

  @override
  String designViewOtherNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ver $count notas recuperadas más',
      one: 'Ver otra nota recuperada',
    );
    return '$_temp0';
  }

  @override
  String get askAnswerIncompleteBody =>
      'La respuesta no llegó a completarse, así que no hay pasajes recuperados que mostrar.';

  @override
  String get askAllPassagesInSourcesBody =>
      'Todos los pasajes recuperados que se usaron para esta respuesta ya aparecen en Fuentes.';

  @override
  String settingsBrowserStorageBody(String mode) {
    return 'En este dispositivo, con el almacenamiento “$mode” del navegador.';
  }

  @override
  String get settingsNothingUploadedBody => 'Tus notas no se suben.';

  @override
  String get editorBold => 'Negrita';

  @override
  String get editorHeading => 'Encabezado';

  @override
  String get editorChecklist => 'Lista de tareas';

  @override
  String get designUncitedBody =>
      'Esta respuesta no cita ningún pasaje, así que no se puede remontar a una nota.';

  @override
  String get settingsAppearance => 'Apariencia';

  @override
  String get titleHowItWorks => 'Cómo funciona Synapse';

  @override
  String get settingsHowItWorks => 'Cómo funciona Synapse';

  @override
  String get settingsHowItWorksSubtitle =>
      'Escribir, encontrar y preguntar, en una página.';

  @override
  String get languageSystemDefault => 'Predeterminado del sistema';

  @override
  String get askAnswering => 'Respondiendo';

  @override
  String get askSubmit => 'Preguntar';

  @override
  String get askGeneratedWithKey => 'Generado con tu clave de API';

  @override
  String get askExtractedFromNotes => 'Extraído de tus notas';

  @override
  String get notesLibraryTitle => 'Tu biblioteca';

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
  String get notesSearchAction => 'Buscar';

  @override
  String get matchByKeywords => 'Encontrado por palabras clave';

  @override
  String get matchByMeaning => 'Encontrado por vectores de palabras';

  @override
  String get matchByBoth => 'Encontrado por ambos';

  @override
  String get matchFallback => 'Encontrado';

  @override
  String get howItWorksIntro =>
      'Un cuaderno que se queda en este dispositivo y puede responder preguntas sobre lo que escribiste.';

  @override
  String get howItWorksWritingTitle => 'Escribir';

  @override
  String get howItWorksWritingBody =>
      'Una nota es una página. Escribe con libertad; se guarda sobre la marcha, en este dispositivo.';

  @override
  String get howItWorksFindingTitle => 'Encontrar';

  @override
  String get howItWorksFindingBody =>
      'La búsqueda combina las palabras que escribes y el sentido de lo que escribiste, a la vez. Cada resultado indica cuál lo encontró.';

  @override
  String get howItWorksAskingTitle => 'Preguntar';

  @override
  String get howItWorksAskingBody =>
      'Ask responde a partir de tus propias notas y muestra los pasajes que usó. Si tus notas no cubren la pregunta, lo dice en lugar de adivinar.';

  @override
  String get howItWorksTwoWaysTitle => 'Dos formas de responder';

  @override
  String get howItWorksTwoWaysBody =>
      'Sin clave de API, la respuesta se extrae de tus notas: texto elegido de lo que escribiste. Con una clave, un modelo redacta la respuesta, con las mismas fuentes a la vista. La clave es opcional.';

  @override
  String get howItWorksDataTitle => 'Tus datos';

  @override
  String get howItWorksDataBody =>
      'No hay cuenta y Synapse no sube tu cuaderno. Con la generación activada y una clave guardada, tu pregunta y los pasajes seleccionados se envían a Groq. El reconocimiento de texto en imágenes usa Google ML Kit, que puede enviar a Google datos de uso y rendimiento.';

  @override
  String get howItWorksSeePrivacy => 'Dónde se guardan tus notas y tu clave';

  @override
  String get howItWorksAddKey => 'Añadir una clave de API';

  @override
  String get editorItalic => 'Cursiva';

  @override
  String get editorCode => 'Código';

  @override
  String get editorImage => 'Imagen';

  @override
  String get editorTags => 'Etiquetas';

  @override
  String notebookDeleteNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Eliminar $count notas?',
      one: '¿Eliminar esta nota?',
    );
    return '$_temp0';
  }

  @override
  String notebookDeleteNoteBody(String title) {
    return '«$title» y sus entradas de índice se eliminarán. Esta acción no se puede deshacer.';
  }

  @override
  String notebookDeleteNotesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count notas y sus entradas de índice se eliminarán. Esta acción no se puede deshacer.',
      one: '1 nota y sus entradas de índice se eliminarán. Esta acción no se puede deshacer.',
    );
    return '$_temp0';
  }

  @override
  String get designShare => 'Compartir';

  @override
  String get designThinking => 'Pensando…';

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
      other: '$count pasajes',
      one: '1 pasaje',
    );
    return '$_temp0';
  }

  @override
  String designImageNotAvailable(String name) {
    return 'Imagen no disponible: $name';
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
      other: '$notes notas de ejemplo cargadas',
      one: '1 nota de ejemplo cargada',
    );
    String _temp1 = intl.Intl.pluralLogic(
      passages,
      locale: localeName,
      other: '$passages pasajes indexados',
      one: '1 pasaje indexado',
    );
    return '$_temp0 y $_temp1. Abre la pestaña Preguntar.';
  }

  @override
  String settingsIndexedPassages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pasajes indexados.',
      one: '1 pasaje indexado.',
    );
    return '$_temp0';
  }

  @override
  String settingsIndexedRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pasajes pendientes.',
      one: '1 pasaje pendiente.',
    );
    return '$_temp0';
  }

  @override
  String settingsKeySavedModel(String model) {
    return 'Clave guardada. Las respuestas las escribirá $model.';
  }

  @override
  String askSavedDate(String date) {
    return 'Guardada el $date';
  }
}
