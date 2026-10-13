import 'package:synapse_core/synapse_core.dart';
import 'package:test/test.dart';

const Map<String, String> _notes = <String, String>{
  'note-coffee':
      'Espresso machine maintenance. Descale the boiler every three months with '
      'citric acid solution. Backflush the group head weekly using a blind '
      'basket. Replace the group gasket annually, or sooner if it leaks.',
  'note-travel':
      'Flight booking checklist. A passport must be valid for six months beyond '
      'arrival. Book aisle seats on long haul flights. Arrange the airport '
      'transfer two days before departure. Travel insurance covers medical '
      'evacuation.',
  'note-tax':
      'Annual tax filing. Collect dividend statements before the deadline. Claim '
      'home office expenses at the flat rate. Pension contributions reduce '
      'taxable income. Submit the return before the January cutoff.',
  'note-training':
      'Marathon training plan. Easy runs stay at a conversational pace. The long '
      'run on Sunday builds endurance. Include one interval session every '
      'week. Taper mileage in the final three weeks before race day.',
};

List<String> _tokens(String text) => text
    .toLowerCase()
    .split(RegExp(r'[^a-z0-9]+'))
    .where((token) => token.isNotEmpty)
    .toList();

class _TfEmbedder {
  _TfEmbedder(Iterable<String> documents) {
    final vocabulary = <String>{};
    for (final document in documents) {
      vocabulary.addAll(_tokens(document));
    }
    terms = vocabulary.toList()..sort();
    for (var i = 0; i < terms.length; i++) {
      positions[terms[i]] = i;
    }
  }

  late final List<String> terms;
  final Map<String, int> positions = <String, int>{};

  int get dimensions => terms.length;

  List<double> embed(String text) {
    final vector = List<double>.filled(terms.length, 0);
    for (final token in _tokens(text)) {
      final position = positions[token];
      if (position != null) vector[position] += 1;
    }
    return vector;
  }
}

class _OverlapKeywordSearch implements KeywordSearch {
  _OverlapKeywordSearch(this.corpus);

  final Map<String, String> corpus;

  @override
  List<String> search(String query, {int limit = 10}) {
    final wanted = _tokens(query).toSet();
    final scored = <(String, int)>[];
    corpus.forEach((id, text) {
      final overlap = _tokens(text).toSet().intersection(wanted).length;
      if (overlap > 0) scored.add((id, overlap));
    });
    scored.sort((a, b) {
      final byScore = b.$2.compareTo(a.$2);
      return byScore != 0 ? byScore : a.$1.compareTo(b.$1);
    });
    return <String>[for (final entry in scored.take(limit)) entry.$1];
  }
}

void main() {
  group('retrieval pipeline end to end', () {
    late Map<String, String> chunkText;
    late Map<String, String> chunkNote;
    late _TfEmbedder embedder;
    late VectorIndex index;
    late List<EvalQuery> queries;

    setUpAll(() {
      const chunker = TextChunker(
        ChunkingConfig(targetChars: 400, maxChars: 600, overlapChars: 60),
      );

      chunkText = <String, String>{};
      chunkNote = <String, String>{};
      final allDocuments = <String>[];

      _notes.forEach((noteId, text) {
        allDocuments.add(text);
        for (final chunk in chunker.chunk(text)) {
          final id = '$noteId#${chunk.index}';
          chunkText[id] = chunk.text;
          chunkNote[id] = noteId;
        }
      });

      embedder = _TfEmbedder(allDocuments);
      index = VectorIndex();
      chunkText.forEach((id, text) {
        index.upsert(id, embedder.embed(text));
      });

      List<String> relevantFor(String noteId) => <String>[
        for (final entry in chunkNote.entries)
          if (entry.value == noteId) entry.key,
      ];

      queries = <EvalQuery>[
        EvalQuery(
          query: 'descale the espresso boiler',
          relevantIds: relevantFor('note-coffee').toSet(),
        ),
        EvalQuery(
          query: 'passport validity for long haul flights',
          relevantIds: relevantFor('note-travel').toSet(),
        ),
        EvalQuery(
          query: 'dividend statements before the tax deadline',
          relevantIds: relevantFor('note-tax').toSet(),
        ),
        EvalQuery(
          query: 'interval session and the weekly long run',
          relevantIds: relevantFor('note-training').toSet(),
        ),
      ];
    });

    test('chunks every note and indexes each chunk', () {
      expect(chunkText, isNotEmpty);
      expect(index.length, chunkText.length);
      expect(chunkNote.values.toSet(), _notes.keys.toSet());
    });

    test('vector-only retrieval finds the right note for every query', () {
      final retriever = HybridRetriever(vectorIndex: index);

      final evaluation = evaluateRetrieval(
        queries: queries,
        retrieve: (query) => <String>[
          for (final hit in retriever.search(
            queryEmbedding: embedder.embed(query),
            candidates: 10,
            limit: 4,
          ))
            hit.chunkId,
        ],
        k: 3,
      );

      expect(evaluation.meanRecall, closeTo(1.0, 1e-12));
      expect(evaluation.mrr, closeTo(1.0, 1e-12));
      expect(evaluation.misses, isEmpty);
    });

    test('hybrid retrieval also finds the right note for every query', () {
      final retriever = HybridRetriever(
        vectorIndex: index,
        keywordSearch: _OverlapKeywordSearch(chunkText),
      );

      final evaluation = evaluateRetrieval(
        queries: queries,
        retrieve: (query) => <String>[
          for (final hit in retriever.search(
            queryEmbedding: embedder.embed(query),
            queryText: query,
            candidates: 10,
            limit: 4,
          ))
            hit.chunkId,
        ],
        k: 3,
      );

      expect(evaluation.meanRecall, closeTo(1.0, 1e-12));
      expect(evaluation.mrr, closeTo(1.0, 1e-12));
    });

    test('the evaluation reports the metric it claims to', () {
      final backwards = index.ids.toList().reversed.toList();
      final evaluation = evaluateRetrieval(
        queries: queries,
        retrieve: (_) => backwards,
        k: 1,
      );

      expect(evaluation.meanRecall, lessThan(1.0));
      expect(evaluation.toString(), contains('recall@1'));
    });

    test('an answer citing its context passes citation validation', () {
      final retriever = HybridRetriever(
        vectorIndex: index,
        keywordSearch: _OverlapKeywordSearch(chunkText),
      );
      const query = 'descale the espresso boiler';

      final hits = retriever.search(
        queryEmbedding: embedder.embed(query),
        queryText: query,
        limit: 3,
      );
      final context = const ContextBuilder(tokenBudget: 500)
          .build(<ContextCandidate>[
            for (final hit in hits)
              ContextCandidate(
                chunkId: hit.chunkId,
                noteId: chunkNote[hit.chunkId]!,
                text: chunkText[hit.chunkId]!,
              ),
          ]);

      expect(context.passages, isNotEmpty);
      expect(context.passages.first.marker, 1);
      expect(context.text, startsWith('[1] '));
      expect(
        context.passages.first.text,
        chunkText[context.passages.first.chunkId],
      );

      final cited = context.citedChunkIds(
        extractNumericMarkers('Descale the boiler quarterly [1].'),
      );
      final validation = validateCitations(
        cited: cited,
        retrieved: context.chunkIds,
      );

      expect(cited, <String>{context.passages.first.chunkId});
      expect(validation.isAcceptable, isTrue);
    });

    test('an answer citing a passage that does not exist is rejected', () {
      final context = const ContextBuilder(tokenBudget: 500)
          .build(<ContextCandidate>[
            ContextCandidate(
              chunkId: 'note-coffee#0',
              noteId: 'note-coffee',
              text: _notes['note-coffee']!,
            ),
          ]);

      final cited = context.citedChunkIds(extractNumericMarkers('See [9].'));
      final validation = validateCitations(
        cited: cited,
        retrieved: context.chunkIds,
      );

      expect(cited, <String>{'unresolved-marker-9'});
      expect(validation.isGrounded, isFalse);
      expect(validation.isAcceptable, isFalse);
    });

    test('a budget too small for any passage yields an empty context', () {
      final hits = HybridRetriever(vectorIndex: index).search(
        queryEmbedding: embedder.embed('descale the espresso boiler'),
        limit: 3,
      );

      final context = const ContextBuilder(tokenBudget: 1)
          .build(<ContextCandidate>[
            for (final hit in hits)
              ContextCandidate(
                chunkId: hit.chunkId,
                noteId: chunkNote[hit.chunkId]!,
                text: chunkText[hit.chunkId]!,
              ),
          ]);

      expect(context.isEmpty, isTrue);
      expect(context.text, isEmpty);
      expect(context.droppedChunkIds, hasLength(hits.length));
    });
  });
}
