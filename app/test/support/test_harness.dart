library;

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/secret_store.dart';
import 'package:synapse_app/domain/attachment_picker.dart';
import 'package:synapse_app/domain/notebook_file_store.dart';
import 'package:synapse_app/domain/note_sharing.dart';
import 'package:synapse_app/domain/repositories.dart';
import 'package:synapse_app/domain/text_extraction.dart';
import 'package:synapse_app/injection.dart';
import 'package:synapse_app/presentation/notebook/indexing_providers.dart';
import 'package:synapse_app/main.dart';
import 'package:synapse_app/app/destinations.dart';

AppDatabase createTestDatabase() => AppDatabase(NativeDatabase.memory());

ProviderContainer createTestContainer(
  AppDatabase database, {
  EmbeddingProvider? embedder,
  TextExtractor? textExtractor,
  ImagePicker? imagePicker,
}) {
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(database),

      secretStoreProvider.overrideWithValue(InMemorySecretStore()),

      isPublicDemoProvider.overrideWithValue(false),
      if (embedder != null)
        activeEmbeddingProviderProvider.overrideWithValue(embedder),
      if (textExtractor != null)
        textExtractorProvider.overrideWithValue(textExtractor),
      if (imagePicker != null)
        imagePickerProvider.overrideWithValue(imagePicker),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

NoteRepository repositoryOf(ProviderContainer container) =>
    container.read(noteRepositoryProvider);

Future<void> pumpApp(
  WidgetTester tester,
  AppDatabase database, {
  String? initialLocation = defaultLocation,
  bool settle = true,
  NoteRepository? repository,
  EmbeddingProvider? embedder,
  ImagePicker? imagePicker,
  NotebookFileStore? fileStore,
  BackgroundIndexer? indexer,
  TextExtractor? textExtractor,
  NoteSharer? noteSharer,
  SecretStore? secretStore,
}) async {
  initializeDateFormatting();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        secretStoreProvider.overrideWithValue(
          secretStore ?? InMemorySecretStore(),
        ),

        isPublicDemoProvider.overrideWithValue(false),
        if (repository != null)
          noteRepositoryProvider.overrideWithValue(repository),
        if (embedder != null)
          activeEmbeddingProviderProvider.overrideWithValue(embedder),
        if (imagePicker != null)
          imagePickerProvider.overrideWithValue(imagePicker),
        if (fileStore != null)
          notebookFileStoreProvider.overrideWithValue(fileStore),
        if (indexer != null)
          backgroundIndexerProvider.overrideWithValue(indexer),
        if (textExtractor != null)
          textExtractorProvider.overrideWithValue(textExtractor),
        if (noteSharer != null)
          noteSharerProvider.overrideWithValue(noteSharer),
      ],
      child: SynapseApp(initialLocation: initialLocation),
    ),
  );
  if (!settle) return;

  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}
