library;

import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:synapse_core/synapse_core.dart';

import 'data/app_database.dart';
import 'data/image_picker.dart';
import 'data/indexer.dart';
import 'data/note_repository_impl.dart';
import 'data/notebook_file_store_platform.dart';
import 'data/note_share.dart';
import 'data/providers.dart';
import 'data/secret_store.dart';
import 'data/text_recognition_platform.dart';
import 'data/vector_search_service.dart';
import 'domain/ask_question.dart';
import 'domain/attachment_picker.dart';
import 'domain/notebook_file_store.dart';
import 'domain/notebook_transfer.dart';
import 'domain/note_sharing.dart';
import 'domain/passage_search.dart';
import 'domain/repositories.dart';
import 'domain/text_extraction.dart';

String? lastKnownStorageMode;

const String inMemoryStorageMode = 'inMemory';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase(
    driftDatabase(
      name: 'synapse',
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
        onResult: (result) {
          lastKnownStorageMode = '${result.chosenImplementation}';

          debugPrint(
            'synapse: storage mode ${result.chosenImplementation}'
            '${result.missingFeatures.isEmpty ? '' : ' (missing: ${result.missingFeatures.join(', ')})'}',
          );
        },
      ),
    ),
  );
  ref.onDispose(database.close);
  return database;
});

final storageModeProvider = Provider<String?>((ref) {
  ref.watch(appDatabaseProvider);
  return lastKnownStorageMode;
});

final activeEmbeddingProviderProvider = Provider<EmbeddingProvider>(
  (ref) => LocalHashEmbeddingProvider(),
);

final vectorSearchProvider = Provider<VectorSearchService>((ref) {
  final provider = ref.watch(activeEmbeddingProviderProvider);
  return VectorSearchService(
    database: ref.watch(appDatabaseProvider),
    providerId: provider.providerId,
  );
});

final textExtractorProvider = Provider<TextExtractor>(
  (ref) => platformTextExtractor(),
);

final imageTextRecognitionAvailableProvider = Provider<bool>(
  (ref) => ref.watch(textExtractorProvider).isAvailable,
);

final noteRepositoryProvider = Provider<NoteRepository>((ref) {
  return DriftNoteRepository(
    database: ref.watch(appDatabaseProvider),
    embeddingProviderId: ref.watch(activeEmbeddingProviderProvider).providerId,
    textExtractor: ref.watch(textExtractorProvider),
    vectorSearch: ref.watch(vectorSearchProvider),
  );
});

final imagePickerProvider = Provider<ImagePicker>(
  (ref) => PlatformImagePicker(),
);

final notebookFileStoreProvider = Provider<NotebookFileStore>(
  (ref) => const PlatformNotebookFileStore(),
);

final noteSharerProvider = Provider<NoteSharer>(
  (ref) => const PlatformNoteSharer(),
);

final notebookTransferProvider = Provider<NotebookTransfer>((ref) {
  return NotebookTransfer(
    repository: ref.watch(noteRepositoryProvider),
    files: ref.watch(notebookFileStoreProvider),
  );
});

final chunkingConfigProvider = Provider<ChunkingConfig>(
  (ref) => const ChunkingConfig(),
);

final secretStoreProvider = Provider<SecretStore>(
  (ref) => const PlatformSecretStore(
    storage: FlutterSecureStorage(
      iOptions: IOSOptions(
        accessibility: KeychainAccessibility.first_unlock_this_device,
      ),
    ),
  ),
);

const String apiKeyStorageKey = 'llm_api_key';

final apiKeyStoreProvider = Provider<SecretStore>((ref) {
  if (kIsWeb) {
    return const PlatformSecretStore(
      storage: FlutterSecureStorage(
        iOptions: IOSOptions(
          accessibility: KeychainAccessibility.first_unlock_this_device,
        ),
        webOptions: WebOptions(useSessionStorage: true),
      ),
    );
  }
  return ref.watch(secretStoreProvider);
});

const String answerGenerationEnabledStorageKey = 'answer_generation_enabled';

final answerGenerationEnabledProvider =
    AsyncNotifierProvider<AnswerGenerationEnabledController, bool>(
      AnswerGenerationEnabledController.new,
    );

class AnswerGenerationEnabledController extends AsyncNotifier<bool> {
  bool _chosen = false;

  Future<void> _writes = Future<void>.value();

  @override
  Future<bool> build() async {
    final stored = await _readStored();

    if (_chosen) return state.value ?? stored;
    return stored;
  }

  Future<void> setEnabled(bool enabled) async {
    if (!state.isLoading && state.value == enabled) return;
    _chosen = true;
    state = AsyncData(enabled);

    final store = ref.read(secretStoreProvider);
    _writes = _writes.then((_) async {
      try {
        await store.write(
          answerGenerationEnabledStorageKey,
          enabled ? 'true' : 'false',
        );
      } on Object {
        // A failed write does not undo the choice for this session.
      }
    });
    await _writes;
  }

  Future<bool> _readStored() async {
    try {
      final raw = await ref
          .watch(secretStoreProvider)
          .read(answerGenerationEnabledStorageKey);

      return raw != 'false';
    } on Object {
      return false;
    }
  }
}

const String llmBaseUrl = 'https://api.groq.com/openai/v1';

const String llmModel = 'openai/gpt-oss-120b';

final apiKeyProvider = FutureProvider<String?>((ref) {
  return ref.watch(apiKeyStoreProvider).read(apiKeyStorageKey);
});

final activeLlmProvider = FutureProvider<LlmProvider>((ref) async {
  final enabled = await ref.watch(answerGenerationEnabledProvider.future);
  final key = await ref.watch(apiKeyProvider.future);
  if (!enabled || key == null || key.trim().isEmpty) {
    return const ExtractiveLlmProvider();
  }
  return OpenAiCompatibleLlmProvider(
    model: llmModel,
    baseUrl: llmBaseUrl,
    apiKey: key,
  );
});

final askQuestionProvider = FutureProvider<AskQuestion>((ref) async {
  return AskQuestion(
    repository: ref.watch(noteRepositoryProvider),
    vectorSearch: ref.watch(vectorSearchProvider),
    llm: await ref.watch(activeLlmProvider.future),
    embedder: ref.watch(activeEmbeddingProviderProvider),
  );
});

const int notesSearchLimit = 30;

final passageSearchProvider = Provider<PassageSearch>((ref) {
  return PassageSearch(
    repository: ref.watch(noteRepositoryProvider),
    vectorSearch: ref.watch(vectorSearchProvider),
    embedder: ref.watch(activeEmbeddingProviderProvider),
    limit: notesSearchLimit,
  );
});

final noteIndexerProvider = Provider<NoteIndexer>((ref) {
  return NoteIndexer(
    repository: ref.watch(noteRepositoryProvider),
    embedder: ref.watch(activeEmbeddingProviderProvider),
    vectorSearch: ref.watch(vectorSearchProvider),
  );
});

final demoNotesProvider = Provider<DemoNotes>((ref) {
  return DemoNotes(
    repository: ref.watch(noteRepositoryProvider),
    indexer: ref.watch(noteIndexerProvider),
  );
});

final isPublicDemoProvider = Provider<bool>((ref) => kIsWeb);

final demoStartupProvider = Provider<DemoStartup>((ref) {
  return DemoStartup(
    demo: ref.watch(demoNotesProvider),
    seedOnStartup: ref.watch(isPublicDemoProvider),
  );
});
