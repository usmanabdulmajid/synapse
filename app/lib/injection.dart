library;

import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:recall_core/recall_core.dart';

import 'data/app_database.dart';
import 'data/note_repository_impl.dart';
import 'data/providers.dart';
import 'data/vector_search_service.dart';
import 'domain/repositories.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase(driftDatabase(name: 'recall'));
  ref.onDispose(database.close);
  return database;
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

final noteRepositoryProvider = Provider<NoteRepository>((ref) {
  return DriftNoteRepository(
    database: ref.watch(appDatabaseProvider),
    embeddingProviderId: ref.watch(activeEmbeddingProviderProvider).providerId,
  );
});

final chunkingConfigProvider = Provider<ChunkingConfig>(
  (ref) => const ChunkingConfig(),
);

final llmConfiguredProvider = Provider<bool>((ref) => false);
