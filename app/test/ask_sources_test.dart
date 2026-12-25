library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/presentation/ask/ask_providers.dart';
import 'package:synapse_app/presentation/ask/ask_sources.dart';

import 'support/strings.dart';

Note note(String id, String title, DateTime saved, {String? paper}) => Note(
  id: id,
  title: title,
  body: '',
  updatedAt: saved,
  createdAt: saved,
  paper: paper,
);

RetrievedPassage passage(String id, String noteId, {int start = 0}) =>
    RetrievedPassage(
      chunkId: '$noteId#$id',
      noteId: noteId,
      text: 'Passage $id from $noteId.',
      start: start,
      end: start + 10,
      score: 1,
    );

Citation citation(int marker, String chunkId, String noteId, {int start = 0}) =>
    Citation(
      marker: marker,
      chunkId: chunkId,
      noteId: noteId,
      start: start,
      end: start + 10,
    );

RetrievedPassage ranked({int? keywordRank, int? vectorRank}) =>
    RetrievedPassage(
      chunkId: 'chunk',
      noteId: 'house',
      text: 'Passage.',
      start: 0,
      end: 8,
      score: 0.5,
      keywordRank: keywordRank,
      vectorRank: vectorRank,
    );

void main() {
  group('the source caption', () {
    test('says which half of retrieval found it, in search\'s own words', () {
      expect(
        AskSource(passage: ranked(keywordRank: 1)).matchLabelIn(englishStrings),
        'Matched by keywords',
      );
      expect(
        AskSource(passage: ranked(vectorRank: 2)).matchLabelIn(englishStrings),
        'Matched by word vectors',
      );
      expect(
        AskSource(passage: ranked(keywordRank: 1, vectorRank: 3))
            .matchLabelIn(englishStrings),
        'Matched by both',
      );

      expect(
        AskSource(passage: ranked(keywordRank: 1))
            .toAnswerSource(englishStrings)
            .subtitle,
        'Matched by keywords',
      );
    });
  });

  final saved = DateTime(2026, 10, 12);
  final notes = [
    note('house', 'House access details', saved, paper: 'pink'),
    note('bike', 'Bike notes', DateTime(2026, 10, 3)),
  ];

  test('the cited passage is primary and the other is the candidate', () {
    final first = passage('0', 'house');
    final second = passage('1', 'bike');
    final state = AskState(
      sources: [first, second],
      citations: [citation(1, first.chunkId, 'house')],
    );

    final cited = citedSources(state, notes);
    final uncited = uncitedSources(state, notes);

    expect(cited, hasLength(1));
    expect(cited.single.marker, 1);
    expect(cited.single.noteTitle(englishStrings), 'House access details');
    expect(cited.single.metadataIn(englishStrings), 'Saved October 12');
    expect(cited.single.toAnswerSource(englishStrings).paper, 'pink');
    expect(cited.single.excerpt, first.text);
    expect(cited.single.toAnswerSource(englishStrings).sourceId, 'house');
    expect(uncited, hasLength(1));
    expect(uncited.single.noteTitle(englishStrings), 'Bike notes');
    expect(uncited.single.marker, isNull);
  });

  test('a repeated citation of one chunk is one primary card', () {
    final first = passage('0', 'house');
    final state = AskState(
      sources: [first],
      citations: [
        citation(1, first.chunkId, 'house'),
        citation(1, first.chunkId, 'house'),
      ],
    );

    expect(citedSources(state, notes), hasLength(1));
  });

  test('a cited passage from an image keeps the attachment in its address', () {
    const recognized = RetrievedPassage(
      chunkId: 'boiler#img-1#0',
      noteId: 'boiler',
      text: 'The pressure was set to 1.2 bar.',
      start: 12,
      end: 45,
      attachmentId: 'img-1',
      score: 1,
    );
    final source = AskSource(passage: recognized);

    expect(source.location, contains('?start=12&end=45'));
    expect(source.location, contains('&attachment=img-1'));
  });

  test('two cited chunks from one note stay two cards', () {
    final first = passage('0', 'house');
    final second = passage('1', 'house');
    final state = AskState(
      sources: [first, second],
      citations: [
        citation(1, first.chunkId, 'house'),
        citation(2, second.chunkId, 'house'),
      ],
    );

    final cited = citedSources(state, notes);
    expect(cited, hasLength(2));
    expect(cited.map((source) => source.noteTitle(englishStrings)).toSet(), {
      'House access details',
    });
    expect(cited[0].passage.chunkId, isNot(cited[1].passage.chunkId));
  });

  test('a missing note still names its passage honestly', () {
    final orphan = passage('0', 'deleted');
    final state = AskState(
      sources: [orphan],
      citations: [citation(1, orphan.chunkId, 'deleted')],
    );

    final source = citedSources(state, notes).single;
    expect(source.noteTitle(englishStrings), 'Note unavailable');
    expect(source.metadataIn(englishStrings), isNull);
    expect(source.excerpt, orphan.text);
  });

  test('a second uncited chunk of a cited note is not another note', () {
    final first = passage('0', 'house');
    final second = passage('1', 'house');
    final state = AskState(
      sources: [first, second],
      citations: [citation(1, first.chunkId, 'house')],
    );

    final cited = citedSources(state, notes);
    final other = uncitedSources(state, notes);

    expect(other, hasLength(1));
    expect(otherRetrievedNoteCount(cited, other), 0);

    final mixed = uncitedSources(
      AskState(
        sources: [first, second, passage('0', 'bike')],
        citations: [citation(1, first.chunkId, 'house')],
      ),
      notes,
    );
    expect(otherRetrievedNoteCount(cited, mixed), 1);
  });

  test('the saved label uses the note date without inventing a year', () {
    expect(savedLabel(englishStrings, DateTime(2026, 10, 12)), 'October 12');
    expect(savedLabel(englishStrings, DateTime(2024, 1, 2)), 'January 2');
  });
}
