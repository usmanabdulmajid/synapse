library;

import 'package:synapse_core/synapse_core.dart';
import 'package:test/test.dart';

PassageMatch match(
  String from,
  String toNote,
  double score, {
  String? toChunk,
}) => PassageMatch(
  fromChunkId: from,
  toChunkId: toChunk ?? '$toNote#${from.split('#').last}',
  toNoteId: toNote,
  score: score,
);

void main() {
  group('ranking', () {
    test('orders by the closest passage and never lists the note itself', () {
      final ranked = rankRelatedNotes(
        noteId: 'read',
        matches: [
          match('read#0', 'read', 1.0),
          match('read#0', 'closer', 0.8),
          match('read#0', 'further', 0.5),
        ],
        passageCounts: const {'read': 1, 'closer': 1, 'further': 1},
      );

      expect(ranked.map((note) => note.noteId), ['closer', 'further']);
      expect(ranked.first.score, closeTo(0.8, 1e-12));

      final best = rankRelatedNotes(
        noteId: 'read',
        matches: [
          match('read#0', 'close', 0.7),
          match('read#1', 'spread', 0.4),
          match('read#1', 'spread', 0.39),
        ],
        passageCounts: const {'read': 2, 'close': 1, 'spread': 1},
      );
      expect(best.map((note) => note.noteId), ['close', 'spread']);
      expect(best.first.score, closeTo(0.7, 1e-12));
    });

    test('drops a note whose closest passage is below the related floor', () {
      final ranked = rankRelatedNotes(
        noteId: 'read',
        matches: [
          match('read#0', 'kept', relatedMinScore),
          match('read#0', 'dropped', relatedMinScore - 0.0001),
        ],
        passageCounts: const {'read': 1, 'kept': 1, 'dropped': 1},
      );

      expect(ranked.map((note) => note.noteId), ['kept']);
    });

    test('takes the best notes when more are related than asked for', () {
      final ranked = rankRelatedNotes(
        noteId: 'read',
        matches: [
          match('read#0', 'third', 0.4),
          match('read#0', 'first', 0.9),
          match('read#0', 'second', 0.6),
        ],
        passageCounts: const {'read': 1, 'first': 1, 'second': 1, 'third': 1},
        limit: 2,
      );

      expect(ranked.map((note) => note.noteId), ['first', 'second']);
    });

    test('rejects a limit that cannot select anything', () {
      expect(
        () => rankRelatedNotes(
          noteId: 'read',
          matches: const <PassageMatch>[],
          passageCounts: const {},
          limit: 0,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('a stable order', () {
    test('breaks a score tie on the note id, not on the match order', () {
      final forwards = rankRelatedNotes(
        noteId: 'read',
        matches: [
          match('read#0', 'zebra', 0.75),
          match('read#0', 'alpha', 0.75),
        ],
        passageCounts: const {'read': 1, 'alpha': 1, 'zebra': 1},
      );
      final backwards = rankRelatedNotes(
        noteId: 'read',
        matches: [
          match('read#0', 'alpha', 0.75),
          match('read#0', 'zebra', 0.75),
        ],
        passageCounts: const {'read': 1, 'alpha': 1, 'zebra': 1},
      );

      expect(forwards.map((note) => note.noteId), ['alpha', 'zebra']);
      expect(backwards, forwards);
    });

    test('is the same list when the same matches are read twice', () {
      final matches = [
        match('read#0', 'beta', 0.6),
        match('read#0', 'alpha', 0.6),
        match('read#1', 'gamma', 0.8),
      ];
      const counts = {'read': 2, 'alpha': 1, 'beta': 1, 'gamma': 1};

      final first = rankRelatedNotes(
        noteId: 'read',
        matches: matches,
        passageCounts: counts,
      );

      final second = rankRelatedNotes(
        noteId: 'read',
        matches: matches.reversed.toList(),
        passageCounts: counts,
      );

      expect(second, first);
      expect(second.map((note) => note.noteId), ['gamma', 'alpha', 'beta']);
    });
  });

  group('near-duplicates', () {
    test('marks a note whose every passage is matched at the threshold', () {
      final ranked = rankRelatedNotes(
        noteId: 'read',
        matches: [
          match('read#0', 'copy', nearDuplicateThreshold),
          match('read#1', 'copy', 0.95),
        ],
        passageCounts: const {'read': 2, 'copy': 2},
      );

      expect(ranked.single.isNearDuplicate, isTrue);
    });

    test('leaves a note that shares one passage merely related', () {
      final ranked = rankRelatedNotes(
        noteId: 'read',
        matches: [
          match('read#0', 'overlap', 1.0),
          match('read#1', 'overlap', 0.1),
        ],
        passageCounts: const {'read': 2, 'overlap': 1},
      );

      expect(ranked.single.isNearDuplicate, isFalse);
    });

    test('does not call two notes duplicates when one is a longer version', () {
      final ranked = rankRelatedNotes(
        noteId: 'read',
        matches: [match('read#0', 'longer', 1.0)],
        passageCounts: const {'read': 1, 'longer': 3},
      );

      expect(ranked.single.isNearDuplicate, isFalse);
    });

    test('the threshold the marking is decided by is a declared value', () {
      List<RelatedNote> ranking(double score) => rankRelatedNotes(
        noteId: 'read',
        matches: [match('read#0', 'other', score)],
        passageCounts: const {'read': 1, 'other': 1},
      );

      expect(ranking(nearDuplicateThreshold).single.isNearDuplicate, isTrue);
      expect(
        ranking(nearDuplicateThreshold - 0.0001).single.isNearDuplicate,
        isFalse,
      );

      expect(nearDuplicateThreshold, greaterThan(relatedMinScore));
      expect(nearDuplicateThreshold, lessThanOrEqualTo(1.0));
      expect(relatedMinScore, greaterThanOrEqualTo(0.0));
    });

    test('a note with no indexed passage is never a duplicate', () {
      final ranked = rankRelatedNotes(
        noteId: 'read',
        matches: [match('read#0', 'empty', 1.0)],

        passageCounts: const {'read': 1, 'empty': 0},
      );

      expect(ranked.single.isNearDuplicate, isFalse);
    });
  });
}
