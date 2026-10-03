# recall

**Ask your own notes questions.** An offline-first notebook that finds notes by
meaning and answers questions using *your notes as the only source*, citing the
passage behind every claim.

> **Status: early.** The retrieval core is built and tested. The Flutter
> application layer is not in this repository yet — see [Roadmap](#roadmap).
> Nothing here is a finished product, and the README will grow a demo link and
> measured retrieval numbers as those exist.

---

## Why this exists

Searching notes by keyword fails the moment you cannot remember the exact word
you used. "What did I decide about the espresso machine?" should not require
recalling that the note says *descaler*.

The fix is retrieval, and retrieval is the part of a RAG system that decides
whether answers are any good — which is why it is the part this project spends
its effort on. The chat box is the easy bit.

## What is here

A Flutter-free Dart package, `packages/recall_core`, containing the parts that
are pure logic:

| Area | What it does |
|---|---|
| **Chunking** | Splits notes on sentence and paragraph boundaries with configurable overlap, and keeps an exact `[start, end)` offset for every chunk so a passage can be highlighted and cited |
| **Similarity** | Cosine and dot-product scoring, with zero vectors scoring `0` rather than `NaN` |
| **Vector index** | Exact in-memory search. Normalises on insert so scoring is a dot product |
| **Rank fusion** | Reciprocal Rank Fusion, merging vector and keyword rankings without needing their scores to be comparable |
| **Hybrid retrieval** | Runs both retrievers and records **why** each result matched — vector rank, keyword rank, or both |
| **Context assembly** | Packs ranked passages into a token budget and assigns the citation markers the model must echo |
| **Citation validation** | Rejects an answer that cites a passage it was never given |
| **Retrieval evaluation** | `precision@k`, `recall@k`, MRR, and a harness that scores a labelled query set |
| **Incremental indexing** | Compares content hashes to re-embed only chunks that actually changed |

## Design decisions

Each of these is a choice with a reason, and the tests encode the reason:

- **Brute-force vector search, not an ANN index.** At this scale an exact scan has
  100% recall, needs no native extension, and behaves identically on Flutter Web.
  Approximate indexes earn their complexity well beyond this range. The upgrade
  path is documented rather than pre-built.
- **Rank fusion, not score fusion.** A cosine similarity of 0.83 and a BM25 score
  of 12.4 share no scale. RRF merges positions, so no calibration is needed.
- **Citations are validated, never trusted.** A marker the model emits with no
  passage behind it resolves to an id that cannot be in the retrieved set, so the
  answer is rejected instead of rendered with a plausible-looking source link.
- **Passages are never truncated to fit the budget.** Half a paragraph can invert
  its meaning. A passage fits whole or it is dropped.
- **Markers are assigned by the retriever, not the model.** The prompt numbers
  passages `[1]`, `[2]`; we map those numbers back to chunk ids ourselves.
- **Deterministic ordering everywhere.** Every sort breaks ties on id, so the
  evaluation harness is reproducible across runs and machines.
- **A clean note is free to re-index.** Identical text produces an empty plan —
  no embedding calls, no deletions.

## Testing

```bash
cd packages/recall_core
dart pub get
dart test
```

**149 tests**, with more test code than implementation code. Alongside unit tests
for each area, the pipeline is exercised end to end — text → chunker → embedder →
index → fusion → evaluation → context → citation validation — over a labelled
query set, asserting both the vector-only and hybrid paths return the correct note
for every query.

Two properties the tests deliberately pin down, because they are the ones that
quietly break:

- an append to a long note re-embeds only the tail, not the whole note
- a citation with no passage behind it fails validation

The end-to-end test uses a deterministic bag-of-words embedder standing in for a
real model. It validates that the plumbing composes; it does not validate
embedding quality, and it is not presented as doing so.

## Roadmap

1. **App layer** — Flutter package, drift/SQLite storage with an FTS5 index for
   the keyword half, Riverpod, and the provider ports wired to real implementations.
2. **Embeddings** — on-device embeddings so semantic search works with no API key,
   with a hosted provider behind the same port.
3. **Answers** — streaming generation with the context-only constraint, and
   citation tap-through to the source note.
4. **Demo** — a public web build running a sample notebook with pre-computed
   embeddings, so semantic search can be tried with no setup and no key.
5. **Measured quality** — a committed retrieval-quality threshold enforced in CI,
   and benchmark numbers at 1k / 5k / 20k chunks in this README.

## License

MIT — see [LICENSE](LICENSE).
