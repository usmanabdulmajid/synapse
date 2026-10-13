library;

import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/failure.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/data/vector_search_service.dart';
import 'package:synapse_app/domain/attachment_picker.dart';
import 'package:synapse_app/domain/attachments.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/library.dart';
import 'package:synapse_app/domain/passage_search.dart';
import 'package:synapse_app/domain/repositories.dart';

import 'support/test_harness.dart';

Note noteWith(String id, String body) => Note(
  id: id,
  title: 'Note $id',
  body: body,
  updatedAt: DateTime(2026, 10, 3, 12),
  createdAt: DateTime(2026, 10, 3, 12),
);

void main() {
  late AppDatabase database;
  late DriftNoteRepository repository;

  setUp(() {
    database = createTestDatabase();
    repository = DriftNoteRepository(
      database: database,
      embeddingProviderId: LocalHashEmbeddingProvider().providerId,
    );
  });

  tearDown(() => database.close());

  Future<void> seedThreeNotes() async {
    await repository.saveNote(
      noteWith('espresso', 'The espresso machine needs a descaler.'),
    );
    await repository.saveNote(
      noteWith('garden', 'The tomatoes need watering twice a week.'),
    );
    await repository.saveNote(
      noteWith('bike', 'Replace the chain every two thousand kilometres.'),
    );
  }

  Future<List<String>> searchIds(String query) async {
    final hits = (await repository.searchKeyword(query, limit: 20)).valueOrNull;
    return [for (final hit in hits!) hit.noteId];
  }

  Future<List<String>> scopedIds(String query, SearchScope scope) async {
    final ids = (await repository.noteIdsForScope(scope)).valueOrNull!;
    final search = PassageSearch(
      repository: repository,
      vectorSearch: VectorSearchService(
        database: database,
        providerId: LocalHashEmbeddingProvider().providerId,
      ),
      embedder: LocalHashEmbeddingProvider(),
      limit: 20,
    );
    final passages = await search(query, noteIds: ids);
    return [for (final passage in passages) passage.noteId];
  }

  group('tags', () {
    test('a note can be given tags, read back, and cleared', () async {
      await seedThreeNotes();

      expect((await repository.tagsOn('espresso')).valueOrNull, isEmpty);

      await repository.setTagsOn('espresso', ['Coffee', 'kitchen']);
      final given = (await repository.tagsOn('espresso')).valueOrNull!;

      expect(given.map((t) => t.name), ['coffee', 'kitchen']);

      expect((await repository.tagsOn('garden')).valueOrNull, isEmpty);

      await repository.setTagsOn('espresso', const <String>[]);
      expect((await repository.tagsOn('espresso')).valueOrNull, isEmpty);
    });

    test('re-tagging replaces rather than accumulates', () async {
      await seedThreeNotes();

      await repository.setTagsOn('espresso', ['coffee', 'kitchen']);
      await repository.setTagsOn('espresso', ['coffee', 'machines']);

      final tags = (await repository.tagsOn('espresso')).valueOrNull!;
      expect(tags.map((t) => t.name), ['coffee', 'machines']);
    });

    test('a tag no note carries is gone from the tag list', () async {
      await seedThreeNotes();

      await repository.setTagsOn('espresso', ['coffee']);
      expect((await repository.listTags()).valueOrNull!.map((t) => t.name), [
        'coffee',
      ]);

      await repository.setTagsOn('espresso', const <String>[]);
      expect((await repository.listTags()).valueOrNull, isEmpty);
    });

    test('blank and repeated names collapse to one tag', () async {
      await seedThreeNotes();

      await repository.setTagsOn('espresso', [' tea ', 'tea', '', '   ']);

      expect(
        (await repository.tagsOn('espresso')).valueOrNull!.map((t) => t.name),
        ['tea'],
      );
      expect((await repository.listTags()).valueOrNull, hasLength(1));
    });

    test('deleting a note takes its links with it, and its tag survives on '
        'the other note', () async {
      await seedThreeNotes();
      await repository.setTagsOn('espresso', ['coffee']);
      await repository.setTagsOn('garden', ['coffee']);

      await repository.deleteNote('espresso');

      expect(
        (await repository.tagsOn('garden')).valueOrNull!.single.name,
        'coffee',
      );
      expect((await repository.listTags()).valueOrNull, hasLength(1));
      expect(
        (await repository.noteIdsForScope(SearchScope.tag('coffee')))
            .valueOrNull,
        {'garden'},
      );
    });
  });

  group('notebooks', () {
    test('a note can be filed and moved between notebooks', () async {
      await seedThreeNotes();
      final work = (await repository.saveNotebook(name: 'Work')).valueOrNull!;
      final home = (await repository.saveNotebook(name: 'Home')).valueOrNull!;

      await repository.setNotebookOn('espresso', work);
      expect(
        (await repository.noteIdsForScope(SearchScope.notebook(work)))
            .valueOrNull,
        {'espresso'},
      );

      await repository.setNotebookOn('espresso', home);
      expect(
        (await repository.noteIdsForScope(SearchScope.notebook(work)))
            .valueOrNull,
        isEmpty,
      );
      expect(
        (await repository.noteIdsForScope(SearchScope.notebook(home)))
            .valueOrNull,
        {'espresso'},
      );
    });

    test('unfiling a note takes it out of every notebook scope', () async {
      await seedThreeNotes();
      final work = (await repository.saveNotebook(name: 'Work')).valueOrNull!;
      await repository.setNotebookOn('espresso', work);

      await repository.setNotebookOn('espresso', null);

      expect(
        (await repository.noteIdsForScope(SearchScope.notebook(work)))
            .valueOrNull,
        isEmpty,
      );

      expect(
        (await repository.listNotes()).valueOrNull!.map((n) => n.id),
        contains('espresso'),
      );
    });

    test('the notebook list carries a note count', () async {
      await seedThreeNotes();
      final work = (await repository.saveNotebook(name: 'Work')).valueOrNull!;
      await repository.setNotebookOn('espresso', work);
      await repository.setNotebookOn('garden', work);

      final notebooks = (await repository.listNotebooks()).valueOrNull!;

      expect(notebooks, hasLength(1));
      expect(notebooks.single.name, 'Work');
      expect(notebooks.single.noteCount, 2);
    });
  });

  group('deleting a notebook', () {
    test('keeps every note, unfiled and still findable', () async {
      await seedThreeNotes();
      final work = (await repository.saveNotebook(name: 'Work')).valueOrNull!;
      await repository.setNotebookOn('espresso', work);
      await repository.setNotebookOn('garden', work);

      final unfiled = (await repository.deleteNotebook(work)).valueOrNull!;

      expect(unfiled, 2);

      final notes = (await repository.listNotes()).valueOrNull!;
      expect(notes.map((n) => n.id), containsAll(['espresso', 'garden']));
      expect(
        notes.firstWhere((n) => n.id == 'espresso').body,
        'The espresso machine needs a descaler.',
      );

      expect((await repository.listNotebooks()).valueOrNull, isEmpty);
      expect(
        (await repository.noteIdsForScope(SearchScope.notebook(work)))
            .valueOrNull,
        isEmpty,
      );

      expect(await searchIds('descaler'), contains('espresso'));
      expect(await searchIds('tomatoes'), contains('garden'));

      expect((await repository.noteIdsForScope(SearchScope.all)).valueOrNull, {
        'espresso',
        'garden',
        'bike',
      });
    });

    test('a notebook holding nothing deletes cleanly', () async {
      await seedThreeNotes();
      final empty = (await repository.saveNotebook(name: 'Empty')).valueOrNull!;

      expect((await repository.deleteNotebook(empty)).valueOrNull, 0);
      expect((await repository.listNotebooks()).valueOrNull, isEmpty);
      expect((await repository.listNotes()).valueOrNull, hasLength(3));
    });
  });

  group('scope resolution', () {
    test('a tag scope selects exactly the notes carrying it', () async {
      await seedThreeNotes();
      await repository.setTagsOn('espresso', ['kitchen']);
      await repository.setTagsOn('garden', ['kitchen']);
      await repository.setTagsOn('bike', ['bike']);

      final kitchen = (await repository.noteIdsForScope(
        SearchScope.tag('kitchen'),
      )).valueOrNull!;

      expect(kitchen, {'espresso', 'garden'});
    });

    test('a tag scope folds the name it is built from', () async {
      await seedThreeNotes();
      await repository.setTagsOn('espresso', ['Kitchen']);

      expect(
        (await repository.noteIdsForScope(SearchScope.tag('  KITCHEN ')))
            .valueOrNull,
        {'espresso'},
      );
    });

    test('a scope naming nothing selects nothing, not everything', () async {
      await seedThreeNotes();

      expect(
        (await repository.noteIdsForScope(SearchScope.tag('absent')))
            .valueOrNull,
        isEmpty,
      );
      expect(
        (await repository.noteIdsForScope(SearchScope.notebook('absent')))
            .valueOrNull,
        isEmpty,
      );
    });

    test('the unnarrowed scope selects every note', () async {
      await seedThreeNotes();

      expect((await repository.noteIdsForScope(SearchScope.all)).valueOrNull, {
        'espresso',
        'garden',
        'bike',
      });
      expect(SearchScope.all.isNarrowed, isFalse);
      expect(SearchScope.tag('x').isNarrowed, isTrue);
      expect(SearchScope.notebook('x').isNarrowed, isTrue);
    });
  });

  group('surviving a restart', () {
    test('tags and a notebook assignment are still there on reopen', () async {
      final directory = await Directory.systemTemp.createTemp('synapse-0012');
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/notebook.sqlite');

      var opened = AppDatabase(NativeDatabase(file));
      var first = DriftNoteRepository(
        database: opened,
        embeddingProviderId: LocalHashEmbeddingProvider().providerId,
      );
      await first.saveNote(
        noteWith('espresso', 'The espresso machine needs a descaler.'),
      );
      final work = (await first.saveNotebook(name: 'Work')).valueOrNull!;
      await first.setTagsOn('espresso', ['coffee', 'kitchen']);
      await first.setNotebookOn('espresso', work);
      await opened.close();

      opened = AppDatabase(NativeDatabase(file));
      addTearDown(opened.close);
      final second = DriftNoteRepository(
        database: opened,
        embeddingProviderId: LocalHashEmbeddingProvider().providerId,
      );

      expect(
        (await second.tagsOn('espresso')).valueOrNull!.map((t) => t.name),
        ['coffee', 'kitchen'],
      );
      final notebooks = (await second.listNotebooks()).valueOrNull!;
      expect(notebooks.map((n) => n.name), ['Work']);
      expect(
        (await second.noteIdsForScope(SearchScope.notebook(work))).valueOrNull,
        {'espresso'},
      );
      expect(
        (await second.noteIdsForScope(SearchScope.tag('coffee'))).valueOrNull,
        {'espresso'},
      );
    });
  });

  group('the real search, narrowed and not', () {
    test('a tag scope cannot return an out-of-scope note, and the wide '
        'search still reaches it', () async {
      await seedThreeNotes();
      await repository.setTagsOn('espresso', ['kitchen']);

      expect(await searchIds('descaler'), contains('espresso'));

      final scoped = await scopedIds('descaler', SearchScope.tag('kitchen'));

      expect(scoped, ['espresso']);
      expect(scoped, isNot(contains('garden')));
    });

    test('a notebook scope cannot return an out-of-scope note', () async {
      await seedThreeNotes();
      final work = (await repository.saveNotebook(name: 'Work')).valueOrNull!;
      await repository.setNotebookOn('espresso', work);

      final scoped = await scopedIds('descaler', SearchScope.notebook(work));

      expect(scoped, ['espresso']);
      expect(
        scoped,
        isNot(contains('garden')),
        reason: 'garden is not in the Work notebook',
      );

      expect(await searchIds('tomatoes'), contains('garden'));
    });

    test(
      'an empty scope narrows to nothing while the wide search still finds',
      () async {
        await seedThreeNotes();
        await repository.setTagsOn('espresso', ['kitchen']);

        expect(await scopedIds('descaler', SearchScope.tag('absent')), isEmpty);
        expect(await searchIds('descaler'), contains('espresso'));
      },
    );
  });

  group('the failing port', () {
    test(
      'an always-failing repository reports a failure, not a throw',
      () async {
        final failing = _AlwaysFailingRepository(repository);

        expect((await failing.listNotebooks()).isErr, isTrue);
        expect((await failing.listTags()).isErr, isTrue);
        expect((await failing.tagsOn('espresso')).isErr, isTrue);
        expect((await failing.noteIdsForScope(SearchScope.all)).isErr, isTrue);
        expect((await failing.deleteNotebook('x')).isErr, isTrue);
        expect((await failing.saveNotebook(name: 'Work')).isErr, isTrue);
        expect((await failing.setNotebookOn('a', null)).isErr, isTrue);
        expect((await failing.setTagsOn('a', const ['x'])).isErr, isTrue);

        expect(
          (await failing.listNotebooks()).failureOrNull,
          isA<StorageFailure>(),
        );
      },
    );
  });
}

class _AlwaysFailingRepository implements NoteRepository {
  _AlwaysFailingRepository(this._real);

  final DriftNoteRepository _real;

  static const Failure _failure = StorageFailure('library unavailable');

  @override
  Future<Result<List<Notebook>>> listNotebooks() async => const Err(_failure);

  @override
  Future<Result<List<Tag>>> listTags() async => const Err(_failure);

  @override
  Future<Result<List<Tag>>> tagsOn(String noteId) async => const Err(_failure);

  @override
  Future<Result<Set<String>>> noteIdsForScope(SearchScope scope) async =>
      const Err(_failure);

  @override
  Future<Result<int>> deleteNotebook(String id) async => const Err(_failure);

  @override
  Future<Result<String>> saveNotebook({
    String? id,
    required String name,
  }) async => const Err(_failure);

  @override
  Future<Result<void>> setNotebookOn(String noteId, String? notebookId) async =>
      const Err(_failure);

  @override
  Future<Result<void>> setTagsOn(String noteId, Iterable<String> names) async =>
      const Err(_failure);

  @override
  Future<Result<List<Note>>> listNotes() => _real.listNotes();

  @override
  Future<Result<Note>> getNote(String id) => _real.getNote(id);

  @override
  Future<Result<Note>> saveNote(Note note) => _real.saveNote(note);

  @override
  Future<Result<void>> deleteNote(String id) => _real.deleteNote(id);

  @override
  Future<Result<List<RetrievedPassage>>> searchKeyword(
    String query, {
    int limit = 20,
  }) => _real.searchKeyword(query, limit: limit);

  @override
  Future<Result<List<Chunk>>> pendingChunks({int limit = 64}) =>
      _real.pendingChunks(limit: limit);

  @override
  Future<Result<void>> storeEmbeddings(Map<String, Float32List> byChunkId) =>
      _real.storeEmbeddings(byChunkId);

  @override
  Future<Result<List<Chunk>>> embeddedChunks() => _real.embeddedChunks();

  @override
  Future<Result<int>> markStaleEmbeddings(String currentProviderId) =>
      _real.markStaleEmbeddings(currentProviderId);

  @override
  Future<Result<Chunk>> getChunk(String chunkId) => _real.getChunk(chunkId);

  @override
  Future<Result<NoteAttachments>> attachmentsOn(String noteId) =>
      _real.attachmentsOn(noteId);

  @override
  Future<Result<String>> attachImage({
    required String noteId,
    required ImagePickResult picked,
    String? description,
  }) => _real.attachImage(
    noteId: noteId,
    picked: picked,
    description: description,
  );

  @override
  Future<Result<void>> removeAttachment(String attachmentId) =>
      _real.removeAttachment(attachmentId);

  @override
  Future<Result<List<RecognisedTextPassage>>> recognisedTextOn(
    String noteId,
    String attachmentId,
  ) => _real.recognisedTextOn(noteId, attachmentId);
}
