# recall

**Ask your own notes questions.** An offline-first notebook that finds notes by
meaning and answers questions using *your notes as the only source*, citing the
passage behind every claim.

> **Status: early, but runnable.** The retrieval core is built and tested (149
> tests), and the Flutter application layer now exists alongside it — storage,
> note editing, keyword search and an on-device embedding pipeline, with 48 more
> tests. What is **not** built yet is the answer flow: the ports and adapters for
> a language model exist, but nothing generates prose from your notes yet, so
> there is no live demo and no measured retrieval-quality number. Both are on the
> roadmap below, and until they exist this README does not claim them.

---

## Why this exists

Searching notes by keyword fails the moment you cannot remember the exact word
you used. "What did I decide about the espresso machine?" should not require
recalling that the note says *descaler*.

The fix is retrieval, and retrieval is the part of a RAG system that decides
whether answers are any good — which is why it is the part this project spends
its effort on. The chat box is the easy bit.

## What is here

Two packages, split along the line between pure logic and everything that needs
a device:

```
recall/
├── packages/recall_core/   pure Dart — no Flutter dependency
└── app/                    the Flutter application
```

### `packages/recall_core` — the retrieval core

A Flutter-free Dart package containing the parts that are pure logic:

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

### `app/` — the Flutter application

| Layer | Contents |
|---|---|
| `core/` | A sealed `Failure` hierarchy and a `Result<T>`; no exception crosses a repository boundary |
| `domain/` | `Note`, `Chunk`, `Citation`, `Answer`; and the ports `NoteRepository`, `EmbeddingProvider`, `LlmProvider`, `SecretStore` |
| `data/` | The drift schema and queries, the FTS5 keyword index, the embedding cache, repository implementation, and the embedding/LLM adapters |
| `presentation/` | Riverpod providers, the notes list with search, and the note editor |

What works today: create, edit and delete notes; they are stored locally and are
keyword-searchable immediately; they are chunked on save; and an on-device
embedding pipeline fills a vector index that supports exact similarity search.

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
- **Embeddings are keyed by content hash *and* provider.** Text is embedded once
  no matter how many notes contain it, re-running the indexer is idempotent, and
  changing the embedding model cannot silently mix two models' vectors — the old
  vectors are simply not the ones that match any more.
- **The default embedder needs no key and no network.** It is a deterministic
  hashing embedder, not a semantic one, and this README will not pretend
  otherwise: it matches vocabulary overlap, so it is the offline floor rather than
  the ceiling. It is the default because "your notes stay on your device" is the
  product promise, and a hosted model is an opt-in upgrade behind the same port.

## Testing

```bash
# the retrieval core — fast, no device needed
cd packages/recall_core
dart pub get
dart test

# the Flutter layer
cd app
flutter pub get
flutter test
```

The drift-generated database code is committed, so a fresh clone runs the app
tests with no code-generation step.

**149 core tests** and **48 app tests**, with more test code than implementation
code. Alongside unit tests for each area, the pipeline is exercised end to end —
text → chunker → embedder → index → fusion → evaluation → context → citation
validation — over a labelled query set, asserting both the vector-only and hybrid
paths return the correct note for every query.

The app tests run against a **real in-memory SQLite**, not a mock, because the
FTS5 index, the chunk offsets and the embedding cache are exactly the parts that
are easy to get subtly wrong. They pin the behaviours that would otherwise break
quietly:

- every chunk's stored offsets reproduce its text from the note body, so a
  citation highlights the right span
- a search for `c++` or `"unclosed` is sanitised rather than thrown at FTS5
- re-running the embedding pass does not grow the cache
- deleting one note does not invalidate an identical sentence shared with another
- a vector from a different embedding model is not searched

Two properties the core tests deliberately pin down, because they are the ones
that quietly break:

- an append to a long note re-embeds only the tail, not the whole note
- a citation with no passage behind it fails validation

The end-to-end test uses a deterministic bag-of-words embedder standing in for a
real model. It validates that the plumbing composes; it does not validate
embedding quality, and it is not presented as doing so.

## Roadmap

1. ~~**App layer** — Flutter package, drift/SQLite storage with an FTS5 index for
   the keyword half, Riverpod, and the provider ports wired to real
   implementations.~~ **Done** — see [What is here](#what-is-here).
2. **Answers** — streaming generation with the context-only constraint, and
   citation tap-through to the source note. The ports and the citation validator
   already exist; the prompt and the streaming surface do not.
3. **Embeddings upgrade** — on-device *neural* embeddings so semantic search works
   with no API key, with the hosted provider behind the same port.
4. **Demo** — a public web build running a sample notebook with pre-computed
   embeddings, so semantic search can be tried with no setup and no key.
5. **Measured quality** — a committed retrieval-quality threshold enforced in CI,
   and benchmark numbers at 1k / 5k / 20k chunks in this README.

## License

MIT — see [LICENSE](LICENSE).
