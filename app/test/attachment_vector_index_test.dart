library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/indexer.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/data/vector_search_service.dart';
import 'package:synapse_app/injection.dart';
import 'package:synapse_app/domain/attachment_picker.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/passage_search.dart';

import 'support/image_bytes.dart';
import 'support/test_harness.dart';

const String recognisedParagraph =
    'The thermostat was replaced during the March service visit.';

const String onlyInTheImage = 'thermostat';

const String bodyText = 'The kettle is on the counter by the window.';

Note theNote({String id = 'n'}) => Note(
  id: id,
  title: 'A note',
  body: bodyText,
  updatedAt: DateTime(2026, 10, 3, 12),
  createdAt: DateTime(2026, 10, 3, 12),
);

void main() {
  late AppDatabase database;
  late DriftNoteRepository repository;
  late VectorSearchService vectorSearch;
  late PassageSearch search;
  late NoteIndexer indexer;

  setUp(() {
    database = createTestDatabase();
    final embedder = LocalHashEmbeddingProvider();
    vectorSearch = VectorSearchService(
      database: database,
      providerId: embedder.providerId,
    );
    repository = DriftNoteRepository(
      database: database,
      embeddingProviderId: embedder.providerId,
      vectorSearch: vectorSearch,
    );
    indexer = NoteIndexer(
      repository: repository,
      embedder: embedder,
      vectorSearch: vectorSearch,
    );
    search = PassageSearch(
      repository: repository,
      vectorSearch: vectorSearch,
      embedder: embedder,
    );
  });

  tearDown(() => database.close());

  Future<void> indexNow() async {
    final result = await indexer.indexPending();
    expect(result.isOk, isTrue, reason: 'indexing must succeed: $result');
  }

  Future<String> attach(String noteId, String text) async {
    final result = await repository.attachImage(
      noteId: noteId,
      picked: PickedImage(pngWithText(text)),
    );
    expect(result.isOk, isTrue, reason: 'the store must succeed: $result');
    return result.valueOrNull!.id;
  }

  test('a removed image is not returned by the vector half of search', () async {
    await repository.saveNote(theNote());
    await indexNow();

    final attachmentId = await attach('n', recognisedParagraph);
    await indexNow();

    final before = await search(onlyInTheImage);
    expect(
      before.map((passage) => passage.attachmentId),
      contains(attachmentId),
      reason:
          'the image has to be in the vector index before the removal can be '
          'shown to take it out: $before',
    );
    expect(
      await database.attachmentChunkCount(attachmentId),
      greaterThan(0),
      reason: 'and its passages have to be rows, not only vectors',
    );

    final removed = await repository.removeAttachment(attachmentId);
    expect(removed.isOk, isTrue);

    expect(
      await database.attachmentChunkCount(attachmentId),
      0,
      reason: 'the rows and their keyword rows go together, as they always did',
    );

    final hits = await search(onlyInTheImage);
    expect(
      hits.where((passage) => passage.attachmentId == attachmentId),
      isEmpty,
      reason:
          'a removed image must not stay findable by the words inside it, and '
          'the vector half answered from a cache nobody invalidated: $hits',
    );
  });

  test('a deleted note is not returned by the vector half of search', () async {
    await repository.saveNote(theNote());
    await indexNow();

    final before = await search('kettle');
    expect(before.map((passage) => passage.noteId), contains('n'));

    final deleted = await repository.deleteNote('n');
    expect(deleted.isOk, isTrue);

    final after = await search('kettle');
    expect(
      after.where((passage) => passage.noteId == 'n'),
      isEmpty,
      reason: 'the vector cache still held the deleted note: $after',
    );
  });

  test('saving new note text invalidates its old vector', () async {
    await repository.saveNote(theNote());
    await indexNow();

    final before = await search('kettle');
    expect(before.map((passage) => passage.noteId), contains('n'));

    await repository.saveNote(
      Note(
        id: 'n',
        title: 'A note',
        body: 'The bicycle is in the shed.',
        updatedAt: DateTime(2026, 10, 4, 12),
        createdAt: DateTime(2026, 10, 3, 12),
      ),
    );

    final after = await search('kettle');
    expect(
      after.where((passage) => passage.noteId == 'n'),
      isEmpty,
      reason: 'the old passage text and vector survived the save: $after',
    );
  });

  test(
    'the note keeps its own text in both halves after the image goes',
    () async {
      await repository.saveNote(theNote());
      await indexNow();
      final attachmentId = await attach('n', recognisedParagraph);
      await indexNow();
      await repository.removeAttachment(attachmentId);

      final hits = await search('kettle');
      expect(
        hits.map((passage) => passage.noteId),
        contains('n'),
        reason: 'removing one image does not remove the note from either half',
      );
      expect(
        hits.where((passage) => passage.attachmentId == attachmentId),
        isEmpty,
        reason: 'and nothing of the image is left in the result',
      );
    },
  );

  test(
    'the binding the container uses is the one that serves the search',
    () async {
      final ownDatabase = createTestDatabase();
      addTearDown(ownDatabase.close);
      final ownEmbedder = LocalHashEmbeddingProvider();
      final container = createTestContainer(ownDatabase, embedder: ownEmbedder);

      final subscription = container.listen(vectorSearchProvider, (_, _) {});
      final service = container.read(vectorSearchProvider);
      final repository = container.read(noteRepositoryProvider);
      final throughTheContainer = PassageSearch(
        repository: repository,
        vectorSearch: service,
        embedder: ownEmbedder,
      );
      final indexer = NoteIndexer(
        repository: repository,
        embedder: ownEmbedder,
        vectorSearch: service,
      );

      await repository.saveNote(theNote());
      final indexed = await indexer.indexPending();
      expect(indexed.isOk, isTrue, reason: 'indexing must succeed: $indexed');

      final attached = await repository.attachImage(
        noteId: 'n',
        picked: PickedImage(pngWithText(recognisedParagraph)),
      );
      final attachmentId = attached.valueOrNull!.id;
      final second = await indexer.indexPending();
      expect(second.isOk, isTrue, reason: 'indexing must succeed: $second');

      final before = await throughTheContainer(onlyInTheImage);
      expect(
        before.map((passage) => passage.attachmentId),
        contains(attachmentId),
        reason: 'the wired-in index is the one the search reads: $before',
      );

      await repository.removeAttachment(attachmentId);

      final after = await throughTheContainer(onlyInTheImage);
      expect(
        after.where((passage) => passage.attachmentId == attachmentId),
        isEmpty,
        reason:
            'reading through the container after the removal must not answer '
            'from the vectors the removal orphaned: $after',
      );

      subscription.close();
    },
  );
}
