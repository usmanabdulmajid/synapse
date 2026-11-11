# synapse

**Ask your own notes questions.** An offline-first notebook that searches your
notes by keyword and by vector, and answers questions using *your notes as the
only source*, citing the passage behind every claim.

**"Notebook" here means the whole collection, and nothing smaller.** There are no
folders: a note belongs to your notebook and to no sub-collection of it, and the
`NotebookFileStore`, `notebook_export.dart`, `notebook_import.dart`,
`notebook_transfer.dart` and the `.synapse.md` suffix all name that whole thing.
That is the only sense the word is used in — an earlier version of the app also
offered a *notebook folder* a note could be filed into, and that concept has been
removed, schema and all.

The default embedder is a deterministic, key-free hashing embedder, so it matches
word overlap rather than meaning, and retrieval works best when a question shares
words with the notes. A meaning-matching hosted embedder is an implementation
behind the same port, and switching to it is one binding. What the default
actually measures is in [Measured retrieval quality](#measured-retrieval-quality)
rather than buried here.

> **Status: the app runs and the gates are green.** Capture, search and
> ask-a-question all run; the pure-Dart core suite and the Flutter suite pass, and
> the web build has been driven in a real browser against real browser storage
> rather than only compiled. Retrieval quality is measured and gated on every test
> run: the test prints the numbers, and they are quoted once below, in
> [Measured retrieval quality](#measured-retrieval-quality). Test counts, the
> level each comes from, and the floors the suite enforces live in one place, the
> [tracker](plan/README.md), so they cannot disagree with themselves.
>
> Nothing is published: this repository has no git remote, so there is **no live
> demo URL**, and the Pages deploy workflow has not run.
>
> With no API key configured, answers come from a **deterministic extractive
> stand-in**, not a language model. It finds the passage that best matches the
> question and quotes it with a citation, which exercises the whole
> retrieval → grounding → citation path without generation; the app labels it a
> demo rather than passing it off as a model.
>
> Two paths the test suite cannot reach are named rather than papered over, and
> both are verified by hand. A key field in Settings selects a hosted answerer.
> The recorded run — 2026-11-11, an Android emulator, Groq's
> `openai/gpt-oss-120b`, the sample notebook — asked *"What is the door code"* and
> got the *Move-in day* passage back with **1 cited note** and a rendered
> citation. That is evidence the provider path works end to end, for the provider
> the two constants in `app/lib/injection.dart` name and no other; it is a
> person's run, not a command's output. The **on-device image-text recognition
> path** is verified the same way: no test can reach the platform recogniser, so
> its verification is a person running the recorded procedure on a real device, in
> [`app/README.md`](app/README.md#text-in-an-image).
>
> One limitation of the key-free stand-in is documented rather than asserted:
> where a note's topic sentence and its answering sentence each share a different
> single word with the question, it cannot always tell them apart and may quote
> the earlier sentence. The regression test that covers the case pins only that
> the answer cites the right note, not which sentence it quotes. With a key the
> answerer is given every sentence in the passage, so the limitation is the
> key-free stand-in's alone.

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
synapse/
├── packages/synapse_core/   pure Dart — no Flutter dependency
└── app/                     the Flutter application
```

### `packages/synapse_core` — the retrieval core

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

The Flutter app is the layer over it. **Where a file lives — which directory
holds a feature, where the ports live, and what is deliberately not a feature —
is owned by [`app/README.md`](app/README.md#where-things-are).**

What works today:

- create, edit and delete notes; stored locally, keyword-searchable immediately,
  chunked on save, and embedded in the background so the vector half picks them
  up without any extra step
- **tags on a note**, and a list that can be narrowed to one: the tag sheet shows
  this note's tags and only those, and the search scope can be pinned to a tag
  without leaving the list
- **checklists** as document structure rather than decoration: a checklist item is
  a bullet with a box, Enter continues the list, and ticking one box leaves every
  other line of the note alone
- **a note chooses its paper**: the editor's colour picker stores the choice with
  the note, and the card, the reader and the answer's source all wear it
- **images**: attach a photograph to a note, see it inline where it was inserted,
  and remove it — with undo
- a key-free hashing embedder filling an exact vector index
- **search that runs both retrievers at once** and explains each result: your
  words are marked in the passage that matched, and the result says whether
  words, meaning or both found it — the same fusion the answer flow uses
- **ask a question** and get an answer streamed back, built only from retrieved
  passages, with every claim cited to the note it came from — or an explicit
  "your notes do not answer this" instead of a guess
- **related notes**: the same vectors, surfaced as a screen of their own, reached
  from the note you are reading rather than searched for
- **citation validation**: a marker the model emits that does not resolve to a
  passage it was actually given is reported as unsupported rather than rendered
  as a source
- **loadable sample notes**, so the app can be tried in one click without writing
  notes first
- **export and import a whole notebook**: plain text out, and an import reports the
  conflicts it found rather than overwriting silently
- **runs in a browser**: the built web app is loaded in headless Chrome, which
  reads back the rendered screen, the address bar and the console
- a **demo mode** that loads the sample notes on the web, and a one-tap clear
- **text in an attached photograph is searchable**, read on the device with no
  key and no network, so a word that appears only in the image finds the note. It
  is a **native-only** feature: the web build compiles no recogniser at all and
  says so where the add button is. The engine behind the port is **verified by
  hand** and not by any test — see
  [`app/README.md`](app/README.md#text-in-an-image)
- **every screen has a URL**, and they are paths rather than fragments, so a link
  to a screen survives a reload and can be shared, the browser's back and forward
  drive the router, and the tab title names the app and the screen it is on. The
  addresses are `/notes`, `/notes/new`, `/notes/<id>`, `/notes/<id>/related`,
  `/ask`, `/ask/other`, `/settings` and the five pages beneath it
  (`/settings/answer`, `/settings/indexing`, `/settings/data`,
  `/settings/privacy`, `/settings/advanced`)

## What it looks like

![A question answered from the user's own notes, with the answer cited back to the passage it came from](docs/answer-cited.png)

Ask a question and the answer is built only from retrieved passages, each claim
citing the note it came from. The source card below the answer is the passage the
answerer was actually given — tapping it opens that note at the cited span.

`docs/answer-cited.png` is a byte-for-byte copy of
`app/test/goldens/answer_panel_cited_light.png` (checked with `cmp`), and the
golden suite verifies the UI against that golden pixel-for-pixel on every run, so
the interface cannot change without the suite noticing. The copy has to be
refreshed whenever the golden is re-recorded.

### Demo mode

The web build loads **sample notes** on first run, so there is something to
search and ask about without writing notes first:

![The web demo on first run: the sample notes and a banner explaining where they came from](docs/demo-notebook.png)

![The same web demo's note editor, with the keyboard hidden](docs/demo-editor.png)

`docs/demo-notebook.png` and `docs/demo-editor.png` are produced by
`app/tool/capture_demo_shot.mjs`, which serves the built web app, drives it in
headless Chrome at the size above with a **fresh profile** — so the first capture
is the first run this paragraph describes — and writes the window to each path.
It asserts the page's title names the app and that each image is not blank,
because the screenshot it replaces spent two weeks saying "Recall" after the
rename. The second capture deep-links to the sample notebook's first note and
photographs the editor **with the keyboard hidden** — the only editor state a
browser can honestly show, since **the web target has no on-screen keyboard**, and
a browser capture of the keyboard-visible state would be a capture of nothing
real. That state is therefore **device-only**, and `app/README.md` says where the
rest of the evidence for it lives. `node app/tool/capture_demo_shot.mjs --check`
re-captures without writing and fails when **either** committed image no longer
matches the app, so a stale screenshot is something a command reports.

The samples are ordinary notes in an ordinary local database — editable,
deletable, and clearable in one tap from Settings — and the list says where they
came from rather than passing them off as the user's own. Seeding is **web-only**
and only when the notebook is empty: a native install is someone's real notebook,
and writing sample notes they did not author into it would not be acceptable —
and it says so, which is also what makes the word mean the collection there.

The sample notes are chosen so the interesting behaviour is demonstrable rather
than asserted: the notes about brewing temperatures make retrieval *rank* rather
than match, one carries an exact token (a door code) that a keyword search finds
verbatim, and nothing in the notebook concerns taxes, wifi or capital cities, so
"your notes do not answer this" can be seen rather than taken on trust.

## Design decisions

Each of these is a choice with a reason, and the tests encode the reason:

- **Brute-force vector search, not an ANN index.** At this scale an exact scan
  returns the true nearest neighbours, needs no native extension, and behaves
  identically on Flutter Web. Approximate indexes earn their complexity well
  beyond this range.
- **Rank fusion, not score fusion.** A cosine similarity and a BM25 score share
  no scale. RRF merges positions, so no calibration is needed.
- **Passages are never truncated to fit the budget.** Half a paragraph can invert
  its meaning: a passage fits whole or it is dropped.
- **Deterministic ordering everywhere.** Every sort breaks ties on id, so the
  evaluation harness is reproducible across runs and machines.
- **A clean note is free to re-index.** Identical text produces an empty plan —
  no embedding calls, no deletions.
- **Embeddings are keyed by content hash.** Text is embedded once no matter how
  many notes contain it, and re-running the indexer is idempotent.
- **The default embedder needs no key and no network.** That is the offline floor
  the local-first promise rests on. It matches word overlap rather than meaning,
  which is why the hybrid runs a keyword retriever alongside it: measured, each
  half wins on different queries (see
  [Measured retrieval quality](#measured-retrieval-quality)). The hosted embedder
  and the hosted answerer are opt-in implementations behind the same ports.
- **The answer contract lives in the tracker, not here.** Citations are validated
  after generation rather than trusted, the markers are assigned by the retriever
  and checked against the context it was given, an ungrounded or uncited answer is
  never presented as sourced, and the key-free stand-in is labelled. Those are
  settled decisions of the flagship spec
  ([0002-flagship-programme.md](plan/0002-flagship-programme.md)); the answer
  panel's four states are fixed by golden tests rather than restated here.

## Measured retrieval quality

**Recall@5 = 1.000 · MRR = 0.815** over nine hand-labelled queries against the
sample notes, with the default key-free embedder, measured through the
production ask path rather than a reimplementation of it.
`app/test/retrieval_eval_test.dart` computes these numbers on every test run and
prints them; they are quoted here rather than carried from anywhere else, and the
test fails the build on a regression. What is deliberately not measured — the
thresholds, and the floor that was promised and never built — is in the
[tracker](plan/README.md).

The same run prints what each half contributes, which is more useful than a
single score:

- keyword-only: recall@5 = 1.000, MRR = 0.796 — close behind the fusion on this
  set.
- On *"How hot should the water be?"*, a paraphrase sharing no distinctive token
  with the note, the vector half ranks the right note first and the keyword half
  ranks it third. That is the argument for running both and fusing by rank.
- **Recall@5 = 1.000 is not "always first".** On *"What temperature for green
  tea?"* the fusion ranks the tea note second (reciprocal rank 0.50) — every query
  finds its note in the top five, which is the floor the test enforces.
- Both halves put the same note first for the exact-token query: the door code
  appears verbatim in one note, and the vector half finds that note too.

Nine queries built from the notebook they measure is enough to catch a
regression and not enough to claim general retrieval quality. A scale
measurement over a synthetic corpus does not exist yet.

## Tests and verification

The commands live in [`app/README.md`](app/README.md#tests-and-gates). What each
test level covers, the counts the gate reports, and the claims it measures as
floors are stated once in the [tracker](plan/README.md).

The web target is the part the host suite cannot reach. `flutter test --platform
chrome` does not compile, because the database layer reaches `dart:ffi`, which the
browser test harness does not have. So the browser half is verified by building
the app and driving it in headless Chrome over the DevTools Protocol, reading back
the tab title, the address bar, the rendered text and the console. That harness,
and the second one for a static host with no rewrite rule, are owned by
[`app/README.md`](app/README.md#urls-reload-and-share) and run as part of the
gate.

## License

MIT — see [LICENSE](LICENSE).
