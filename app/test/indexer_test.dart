library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/failure.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/indexer.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/data/sample_notebook.dart';
import 'package:synapse_app/data/vector_search_service.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/repositories.dart';

import 'support/test_harness.dart';

class CountingEmbedder implements EmbeddingProvider {
  CountingEmbedder({this.failOnBatch});

  int embeddedCount = 0;

  int callCount = 0;

  final Set<String> distinctTexts = <String>{};

  final int? failOnBatch;

  @override
  String get providerId => 'counting';

  @override
  int get dimensions => 4;

  @override
  Future<Result<Float32List>> embedOne(String text) async {
    distinctTexts.add(text);
    return Ok(Float32List.fromList([1, 0, 0, 0]));
  }

  @override
  Future<Result<List<Float32List>>> embed(List<String> texts) async {
    callCount++;
    if (failOnBatch == callCount) {
      return const Err(NetworkFailure('embedder unavailable'));
    }
    embeddedCount += texts.length;
    distinctTexts.addAll(texts);
    return Ok([
      for (final _ in texts) Float32List.fromList([1, 0, 0, 0]),
    ]);
  }
}

void main() {
  late var database = createTestDatabase();
  late DriftNoteRepository repository;

  setUp(() {
    database = createTestDatabase();
    repository = DriftNoteRepository(
      database: database,
      embeddingProviderId: 'counting',
    );
  });

  tearDown(() => database.close());

  Future<Note> saveNote(String id, String body, {String title = 'Note'}) {
    final when = DateTime(2026, 10, 3);
    return repository
        .saveNote(
          Note(
            id: id,
            title: title,
            body: body,
            updatedAt: when,
            createdAt: when,
          ),
        )
        .then((result) => result.valueOrNull!);
  }

  String longBody(String sentence, [int times = 40]) =>
      List.filled(times, sentence).join(' ');

  String distinctBody(int count) =>
      [for (var i = 0; i < count; i++) 'Entry number $i recorded here.']
          .join(' ');

  group('NoteIndexer', () {
    test('embeds everything waiting and reports it complete', () async {
      await saveNote('a', longBody('The kettle boils at one hundred degrees.'));
      final embedder = CountingEmbedder();
      final indexer = NoteIndexer(repository: repository, embedder: embedder);

      final summary = (await indexer.indexPending()).valueOrNull!;

      expect(summary.embedded, greaterThan(0));
      expect(summary.remaining, 0);
      expect(summary.isComplete, isTrue);
      expect(embedder.embeddedCount, greaterThan(0));
    });

    test('a second run has nothing to do', () async {
      await saveNote('a', longBody('Stable text about tea and coffee.'));
      final embedder = CountingEmbedder();
      final indexer = NoteIndexer(repository: repository, embedder: embedder);
      await indexer.indexPending();

      final callsAfterFirst = embedder.callCount;
      final second = (await indexer.indexPending()).valueOrNull!;

      expect(second.embedded, 0);
      expect(second.remaining, 0);

      expect(embedder.callCount, callsAfterFirst);
    });

    test('an empty notebook is a no-op, not an error', () async {
      final indexer = NoteIndexer(
        repository: repository,
        embedder: CountingEmbedder(),
      );

      final result = await indexer.indexPending();

      expect(result.isOk, isTrue);
      expect(result.valueOrNull!.embedded, 0);
    });

    test(
      'identical chunks are embedded once, however many notes hold them',
      () async {
        final body = longBody('An identical sentence recorded once.', 80);
        await saveNote('a', body);
        await saveNote('b', body);

        final pending = (await repository.pendingChunks(limit: 300))
            .valueOrNull!;
        final hashes = [for (final chunk in pending) chunk.contentHash];
        final distinctHashes = hashes.toSet();
        expect(
          distinctHashes.length,
          lessThan(hashes.length),
          reason: 'the fixture must actually contain repeated chunk text',
        );

        final embedder = CountingEmbedder();
        final summary = (await NoteIndexer(
          repository: repository,
          embedder: embedder,
        ).indexPending(batchSize: 500)).valueOrNull!;

        expect(summary.remaining, 0);
        expect(
          summary.embedded,
          distinctHashes.length,
          reason: 'chunks sharing a hash must be counted once',
        );

        expect(
          embedder.distinctTexts.length,
          distinctHashes.length,
          reason: 'the embedder must see each distinct text exactly once',
        );
        expect(
          embedder.distinctTexts.length,
          lessThan(hashes.length),
          reason: 'the embedder must not be asked for the same text twice',
        );
      },
    );

    test(
      'the queue is drained even when a batch overlaps a later one',
      () async {
        await saveNote('a', longBody('Repeated sentence about espresso.', 200));
        final indexer = NoteIndexer(
          repository: repository,
          embedder: CountingEmbedder(),
        );

        final summary = (await indexer.indexPending(batchSize: 1)).valueOrNull!;

        expect(summary.remaining, 0);
        expect(
          await database.pendingEmbeddingCount('counting'),
          0,
          reason: 'the database itself must agree the queue is empty',
        );
      },
    );

    test('an embedder failure is surfaced, not swallowed', () async {
      await saveNote('a', longBody('Some text needing a vector.'));
      final indexer = NoteIndexer(
        repository: repository,
        embedder: CountingEmbedder(failOnBatch: 1),
      );

      final result = await indexer.indexPending();

      expect(result.isErr, isTrue);
      expect(result.failureOrNull, isA<NetworkFailure>());
    });

    test('stops at maxBatches and reports work remaining', () async {
      await saveNote('a', distinctBody(200));

      final indexer = NoteIndexer(
        repository: repository,
        embedder: CountingEmbedder(),
        maxBatches: 2,
      );

      final summary = (await indexer.indexPending(batchSize: 1)).valueOrNull!;

      expect(summary.batches, 2);
      expect(summary.remaining, greaterThan(0));
      expect(summary.isComplete, isFalse);
    });

    test('refreshes the vector index so new vectors are searchable', () async {
      await saveNote('a', 'The spare key is under the third flowerpot.');
      final search = VectorSearchService(
        database: database,
        providerId: 'counting',
      );
      final indexer = NoteIndexer(
        repository: repository,
        embedder: CountingEmbedder(),
        vectorSearch: search,
      );

      await indexer.indexPending();

      final hits = await search.search(Float32List.fromList([1, 0, 0, 0]));
      expect(hits, isNotEmpty);
      expect(hits.first.noteId, 'a');
    });
  });

  group('DemoNotebook', () {
    NoteIndexer indexerWith(CountingEmbedder embedder) =>
        NoteIndexer(repository: repository, embedder: embedder);

    test('loads every sample note and indexes them', () async {
      final demo = DemoNotebook(
        repository: repository,
        indexer: indexerWith(CountingEmbedder()),
      );

      final summary = (await demo.load()).valueOrNull!;

      expect(summary.isComplete, isTrue);
      final notes = (await repository.listNotes()).valueOrNull!;
      expect(notes, hasLength(sampleNotebook.length));
    });

    test('the loaded notes are keyword-searchable straight away', () async {
      final demo = DemoNotebook(
        repository: repository,
        indexer: indexerWith(CountingEmbedder()),
      );
      await demo.load();

      final hits = (await repository.searchKeyword('flowerpot')).valueOrNull!;

      expect(hits, isNotEmpty);
      expect(hits.first.noteId, 'demo-move-in');
    });

    test('the loaded notes are vector-searchable too', () async {
      final search = VectorSearchService(
        database: database,
        providerId: 'counting',
      );
      final demo = DemoNotebook(
        repository: repository,
        indexer: NoteIndexer(
          repository: repository,
          embedder: CountingEmbedder(),
          vectorSearch: search,
        ),
      );
      await demo.load();

      final hits = await search.search(Float32List.fromList([1, 0, 0, 0]));

      expect(hits, isNotEmpty);
    });

    test('refuses to mix samples into an existing notebook', () async {
      await saveNote('mine', 'My own important note.');
      final demo = DemoNotebook(
        repository: repository,
        indexer: indexerWith(CountingEmbedder()),
      );

      final result = await demo.load();

      expect(result.isErr, isTrue);
      expect(result.failureOrNull, isA<DemoNotebookConflict>());

      final notes = (await repository.listNotes()).valueOrNull!;
      expect(notes, hasLength(1));
      expect(notes.single.id, 'mine');
    });

    test('does not call the embedder when it refuses', () async {
      await saveNote('mine', 'My own note.');
      final embedder = CountingEmbedder();
      final demo = DemoNotebook(
        repository: repository,
        indexer: indexerWith(embedder),
      );

      await demo.load();

      expect(embedder.callCount, 0);
    });

    test('replaceExisting clears the notebook first', () async {
      await saveNote('mine', 'My own note.');
      final demo = DemoNotebook(
        repository: repository,
        indexer: indexerWith(CountingEmbedder()),
      );

      final summary = (await demo.load(replaceExisting: true)).valueOrNull!;

      final notes = (await repository.listNotes()).valueOrNull!;
      expect(notes, hasLength(sampleNotebook.length));
      expect(notes.map((n) => n.id), isNot(contains('mine')));
      expect(summary.isComplete, isTrue);
    });

    test('loading twice does not produce duplicates', () async {
      final demo = DemoNotebook(
        repository: repository,
        indexer: indexerWith(CountingEmbedder()),
      );
      await demo.load();

      final second = await demo.load(replaceExisting: true);

      expect(second.isOk, isTrue);
      final notes = (await repository.listNotes()).valueOrNull!;
      expect(notes, hasLength(sampleNotebook.length));
    });

    test('the sample notebook covers the behaviours it claims to', () {
      final ids = sampleNotebook.map((n) => n.id).toSet();
      expect(ids, containsAll(['demo-coffee', 'demo-tea', 'demo-move-in']));

      final allText = sampleNotebook.map((n) => n.body).join(' ').toLowerCase();

      expect(allText, contains('4417'));

      expect(allText, contains('degrees'));

      expect(allText, isNot(contains('tax')));
      expect(allText, isNot(contains('password')));
      expect(allText, isNot(contains('wifi')));
    });

    test('sample note ids are unique', () {
      final ids = sampleNotebook.map((n) => n.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
    });

    test('hasSampleNotes detects a loaded notebook', () {
      expect(hasSampleNotes(['demo-coffee', 'mine']), isTrue);
      expect(hasSampleNotes(['mine', 'other']), isFalse);
      expect(hasSampleNotes(const []), isFalse);
    });
  });
}
