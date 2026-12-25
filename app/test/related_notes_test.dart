library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/failure.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/related_notes.dart';
import 'package:synapse_app/domain/repositories.dart';
import 'package:synapse_core/synapse_core.dart';

class EmbeddedPassagesRepository implements NoteRepository {
  EmbeddedPassagesRepository(this.passages, {this.failure});

  final List<Chunk> passages;

  final Failure? failure;

  @override
  Future<Result<List<Chunk>>> embeddedChunks() async =>
      failure == null ? Ok(passages) : Err(failure!);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class DeclaredVectorSearch implements VectorSearch {
  DeclaredVectorSearch(this.byVector, {this.failure});

  final Map<String, List<VectorHit>> byVector;

  final String? failure;

  int calls = 0;

  double? lastMinScore;

  int? lastLimit;

  @override
  Future<List<VectorHit>> search(
    List<double> queryVector, {
    int limit = 20,
    double minScore = 0.0,
    Set<String>? noteIds,
  }) async {
    calls++;
    lastLimit = limit;
    lastMinScore = minScore;
    if (failure case final message?) throw StateError(message);

    var hits = byVector[queryVector.join(',')] ?? const <VectorHit>[];
    if (noteIds != null) {
      hits = [
        for (final hit in hits)
          if (noteIds.contains(hit.noteId)) hit,
      ];
    }

    return calls.isEven ? hits.reversed.toList() : hits;
  }

  int invalidations = 0;

  @override
  void invalidate() => invalidations++;
}

Chunk passage({
  required String noteId,
  required int index,
  required String text,
  required List<double> vector,
  int start = 0,
}) => Chunk(
  id: Chunk.chunkId(noteId, index),
  noteId: noteId,
  index: index,
  text: text,
  start: start,
  end: start + text.length,
  contentHash: 'hash-$noteId-$index',
  embedding: Float32List.fromList(vector),
);

VectorHit hit(String chunkId, String noteId, double score) => VectorHit(
  chunkId: chunkId,
  noteId: noteId,
  text: 'passage $chunkId',
  start: 0,
  end: 1,
  score: score,
  rank: 1,
);

RelatedNotes relatedNotes(
  List<Chunk> passages,
  VectorSearch search, {
  Failure? failure,
  int limit = 5,
}) => RelatedNotes(
  repository: EmbeddedPassagesRepository(passages, failure: failure),
  vectorSearch: search,
  limit: limit,
);

void main() {
  test('a note is never its own relative', () async {
    final search = DeclaredVectorSearch({
      '1.0,0.0': [hit('read#0', 'read', 1.0), hit('other#0', 'other', 0.8)],
    });

    final result = await relatedNotes([
      passage(noteId: 'read', index: 0, text: 'a', vector: [1, 0]),
      passage(noteId: 'other', index: 0, text: 'b', vector: [0, 1]),
    ], search)('read');

    expect(result.isOk, isTrue);
    expect(result.valueOrNull!.map((note) => note.noteId), ['other']);
    expect(result.valueOrNull!.single.score, closeTo(0.8, 1e-12));
  });

  test('the vector port is asked at the declared related floor', () async {
    final search = DeclaredVectorSearch({
      '1.0,0.0': [hit('other#0', 'other', 0.8)],
    });

    await relatedNotes([
      passage(noteId: 'read', index: 0, text: 'a', vector: [1, 0]),
      passage(noteId: 'other', index: 0, text: 'b', vector: [0, 1]),
    ], search)('read');

    expect(search.lastMinScore, relatedMinScore);
  });

  test('a note with no indexed passage has nothing related to it', () async {
    final search = DeclaredVectorSearch(const {});

    final result = await relatedNotes([
      passage(noteId: 'other', index: 0, text: 'b', vector: [0, 1]),
    ], search)('read');

    expect(result.isOk, isTrue);
    expect(result.valueOrNull, isEmpty);
    expect(search.calls, 0);
  });

  test('the list is the same across two reads of the same note', () async {
    final search = DeclaredVectorSearch({
      '1.0,0.0': [
        hit('zebra#0', 'zebra', 0.6),
        hit('alpha#0', 'alpha', 0.6),
        hit('best#0', 'best', 0.8),
      ],
    });
    final useCase = relatedNotes([
      passage(noteId: 'read', index: 0, text: 'a', vector: [1, 0]),
      passage(noteId: 'alpha', index: 0, text: 'b', vector: [0, 1]),
      passage(noteId: 'zebra', index: 0, text: 'c', vector: [0, 1]),
      passage(noteId: 'best', index: 0, text: 'd', vector: [0, 1]),
    ], search);

    final first = await useCase('read');
    final second = await useCase('read');

    expect(first.valueOrNull!.map((note) => note.noteId), [
      'best',
      'alpha',
      'zebra',
    ]);
    expect(second.valueOrNull, first.valueOrNull);
  });

  test('two notes that say the same thing are marked as duplicates', () async {
    final search = DeclaredVectorSearch({
      '1.0,0.0': [hit('copy#0', 'copy', 1.0)],
      '0.0,1.0': [hit('copy#1', 'copy', 1.0)],
    });

    final result = await relatedNotes([
      passage(noteId: 'read', index: 0, text: 'a', vector: [1, 0]),
      passage(noteId: 'read', index: 1, text: 'b', vector: [0, 1]),
      passage(noteId: 'copy', index: 0, text: 'a', vector: [1, 0]),
      passage(noteId: 'copy', index: 1, text: 'b', vector: [0, 1]),
    ], search)('read');

    expect(result.valueOrNull!.single.isNearDuplicate, isTrue);
  });

  test(
    'a notebook that cannot be read is a failure, not an empty list',
    () async {
      final search = DeclaredVectorSearch(const {});

      final result = await relatedNotes(
        const <Chunk>[],
        search,
        failure: const StorageFailure('the passages could not be read'),
      )('read');

      expect(result.isErr, isTrue);
      expect(result.failureOrNull, isA<StorageFailure>());
    },
  );

  test('an index that cannot be searched is a failure too', () async {
    final search = DeclaredVectorSearch(
      const {},
      failure: 'the in-memory index is gone',
    );

    final result = await relatedNotes([
      passage(noteId: 'read', index: 0, text: 'a', vector: [1, 0]),
    ], search)('read');

    expect(result.isErr, isTrue);
  });

  test('a limit that cannot select anything is rejected', () {
    expect(
      () => relatedNotes(
        const <Chunk>[],
        DeclaredVectorSearch(const {}),
        limit: 0,
      ),
      throwsA(isA<AssertionError>()),
    );
  });
}
