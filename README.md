# synapse

**Ask your own notes questions.** An offline-first notebook that searches your
notes by keyword and by vector, and answers questions using *your notes as the
only source*, citing the passage behind every claim.

Search quality is honest about itself: out of the box the embedder matches
vocabulary, not meaning, so retrieval works best when your question shares words
with your notes. **Semantic** search needs the hosted embedder, which is one
binding change behind the same port. The measured evidence for that limitation
is under [Design decisions](#design-decisions) rather than buried here.

> **Status: works end to end on web and native, not yet published.** Capture,
> search and ask-a-question all run, and the gate that proves it is green — the
> counts live in [Testing](#testing), in one place, so they cannot disagree with
> themselves. The web build has been run in a real browser against
> real browser storage — not just compiled — and retrieval quality is **measured
> and gated in the test suite** (recall@5 = 1.00, MRR = 0.82 over nine labelled
> queries; see [Measured retrieval quality](#measured-retrieval-quality)). One
> thing is deliberately missing rather than half-built: there is **no live demo
> URL yet**, because nothing is pushed. The README will not claim one until it
> resolves.
>
> One thing to be clear about up front: with no API key configured, answers come
> from a **deterministic extractive stand-in**, not a language model. It finds
> the passage that best matches your question and quotes it with a citation. That
> exercises the entire retrieval → grounding → citation path honestly, and it is
> what makes the app work offline with no account — but it is not generation, and
> the app labels it as a demo rather than passing it off as a model. Reading text
> out of a photograph has the same shape of limit, one device further out: the
> platform recogniser behind the extraction port needs a **real phone**, so the
> on-device path is written, its Dart side is tested, and it is **unverified** —
> `app/README.md` says so and records what would close it.
>
> It has one limitation worth stating rather than discovering: when a note's topic
> sentence and its answering sentence each share a *different* single word with the
> question, it cannot tell them apart and may quote the topic sentence. "What did
> we agree about pricing?" is the example — the note says both "pricing tiers" and
> "we agreed", and related words are not spelled alike. Adding a key removes the
> limitation entirely, because the model is given every sentence in the passage.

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
└── app/                    the Flutter application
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

### `app/` — the Flutter application

| Layer | Contents |
|---|---|
| `core/` | A sealed `Failure` hierarchy and a `Result<T>`; no exception crosses a repository boundary |
| `domain/` | `Note`, `Chunk`, `Citation`, `Answer`; and the ports `NoteRepository`, `EmbeddingProvider`, `LlmProvider`, `SecretStore` |
| `data/` | The drift schema and queries, the FTS5 keyword index, the embedding cache, repository implementation, and the embedding/LLM adapters |
| `presentation/` | Riverpod providers, the notes list with search, and the note editor |

What works today:

- create, edit and delete notes; stored locally, keyword-searchable immediately,
  chunked on save, and **embedded in the background** so semantic search picks
  them up without any extra step
- an on-device embedding pipeline filling an exact vector index
- **search that runs both retrievers at once** and explains each result: your
  words are marked in the passage that matched, and the result says whether
  words, meaning or both found it — the same fusion the answer flow uses
- **ask a question** and get an answer streamed back, built only from retrieved
  passages, with every claim cited to the note it came from — or an explicit
  "your notes do not answer this" instead of a guess
- **citation validation**: a marker the model emits that does not resolve to a
  passage it was actually given is reported as unsupported rather than rendered
  as a source
- bring your own key for a written answer; without one, the extractive stand-in
- a **loadable sample notebook**, so the app can be tried in one click without
  writing notes first
- **runs in a browser**: verified by loading the built web app in headless
  Chrome and confirming it opens its database over IndexedDB, seeds the sample
  notebook, and lists the result — with no exceptions
- a **demo mode** that loads the sample notebook on the web, and a one-tap clear
- **text in an attached photograph is searchable**, read on the device with no key
  and no network, so a word that appears only in the image finds the note. It is a
  **native-only** feature: the web build compiles no recogniser at all and says so
  where the add button is — checked in `app/README.md` rather than assumed. The
  on-device path itself is **unverified**: it needs a real phone, and no test
  covers the engine
- **every screen has a URL**: `/notes`, `/notes/<id>`, `/ask` and `/settings` are
  paths rather than fragments, so a link to a screen survives a reload and can be
  shared, the browser's back and forward drive the router, and the tab title names
  the app and the screen it is on

## What it looks like

![A question answered from the user's own notes, with the answer cited back to the passage it came from](docs/answer-cited.png)

Ask a question and the answer is built only from retrieved passages, each claim
citing the note it came from. The source card below the answer is the passage the
model was actually given — tapping it opens that note at the cited span.

The image is `app/test/goldens/answer_panel_cited_light.png`, which the test
suite verifies pixel-for-pixel, so it cannot drift from the real UI without the
build failing first.

### Demo mode

The web build loads a **sample notebook** on first run, so there is something to
search and ask about without writing notes first:

![The web demo on first run: seven sample notes and a banner explaining where they came from](docs/demo-notebook.png)

The samples are ordinary notes in an ordinary local database — editable,
deletable, and clearable in one tap from Settings — and the list says where they
came from rather than passing them off as the user's own. Seeding is **web-only**
and only when the notebook is empty: a native install is someone's real notebook,
and writing seven notes they did not author into it would not be acceptable.

The sample notes are chosen so the interesting behaviour is demonstrable rather
than asserted. There are two notes about brewing temperatures, so retrieval has to
*rank* rather than match; one carries an exact token (a door code) that a keyword
index finds and a hashing embedder does not; and nothing in the notebook concerns
taxes, wifi or capital cities, so "your notes do not answer this" can be seen
rather than taken on trust.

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
  Measured against the sample notebook, it is weak enough to be worth stating
  plainly: for the query *"What temperature for green tea?"* it scores the
  **coffee** note (0.302) above the **tea** note (0.199), because shorter chunks
  produce denser vectors. That is why the hybrid runs a keyword retriever
  alongside it — keyword ranking puts the tea note first — and why the tests
  assert the answer a visitor sees rather than a vector ranking.
- **An answer is never presented more confidently than it was verified.** The UI
  distinguishes three states: *cited* (markers resolved, sources tappable),
  *uncited* (text shown but marked untraceable), and *ungrounded* (the model
  cited a passage it was never given — reported as an error). Anything else would
  let a confident wrong answer look sourced.
- **Streaming and validation are separate concerns.** Text streams for
  responsiveness, but a partial answer cannot be validated — a marker may still
  be in flight — so the grounding verdict is attached when the stream ends.
- **The demo stand-in is labelled.** With no key, answers are extracted from the
  retrieved passages rather than generated. The UI says "Demo mode" and the
  README says it here, because a fake quietly standing in for a model is exactly
  the kind of claim this project exists to avoid.

## Measured retrieval quality

**Recall@5 = 1.00 · MRR = 0.82** over nine hand-labelled queries against the sample
notebook, with the default on-device embedder, measured through the production ask
path rather than a reimplementation of it. `app/test/retrieval_eval_test.dart`
computes these numbers on every test run and **fails the build if recall drops, if
MRR falls below 0.66, or if the vector half stops carrying paraphrases**.

What the measurement actually shows — and this is more useful than a single score:

| Query | hybrid rank | keyword-only rank | vector-only rank |
|---|---|---|---|
| "What is the front door code?" | 1 | 1 | 1 |
| "What tyre pressure for the road tyres?" | 1 | 1 | 1 |
| "What temperature for green tea?" | **2** | 1 | 2 |
| "How hot should the water be?" *(paraphrase)* | **2** | 3 | **1** |

Both halves find an exact token — the door code appears verbatim in one note, and
either retriever gets it. The interesting cases are the other two. On the
paraphrase, **keyword ranks the right note third and the vector half ranks it
first**, which is the entire argument for running both and fusing by rank rather
than shipping one. On the tea question, keyword is right and the vector half is
second — the hashing embedder is not a semantic model, and this is what that costs.

Aggregate MRR is close between the halves (keyword 0.80, vector 0.86 on this set),
so this README does **not** claim the vector half is weaker overall. An earlier
draft of this file asserted exactly that, and the measurement falsified it; the
narrower claim above is what the data supports. Nine queries built from the
notebook they measure is enough to catch a regression and not enough to claim
general retrieval quality.

## Testing

```bash
# the retrieval core — fast, no device needed
cd packages/synapse_core
dart pub get
dart test

# the Flutter layer
cd app
flutter pub get
flutter test
```

The drift-generated database code is committed, so a fresh clone runs the app
tests with no code-generation step.

**203 core tests** and **379 app tests**, plus 12 golden images.

Measured test-to-implementation ratio, because the figure is worth stating
precisely rather than as a boast: the retrieval core has **1.2×** as much test
code as implementation (2,619 vs 2,146 lines), and the Flutter app has reached
**1.1×** (9,304 vs 8,567). The core is where the algorithms live and where
testing pays off most; the app layer is mostly widgets and wiring, and 2,367 of
its lines — 22% — are drift's generated schema code rather than anything hand
written.

So the repository has more test code than implementation — 11,923 lines against
10,713 — but only because the generated schema is excluded from the count.
Include it and the claim inverts. That is why the number is stated with its
boundary rather than as a headline.

The app suite includes golden images of the four answer states, in both light and dark,, so a layout
regression in how an answer presents its citations fails the normal `flutter
test` gate rather than a separate one nobody runs.

Alongside unit tests for each area, the pipeline is exercised end to end — text →
chunker → embedder → index → fusion → evaluation → context → citation validation
— over a labelled query set, asserting both the vector-only and hybrid paths
return the correct note for every query.

The app tests run against a **real in-memory SQLite**, not a mock, because the
FTS5 index, the chunk offsets and the embedding cache are exactly the parts that
are easy to get subtly wrong. They pin the behaviours that would otherwise break
quietly:

- every chunk's stored offsets reproduce its text from the note body, so a
  citation highlights the right span
- a search for `c++` or `"unclosed` is sanitised rather than thrown at FTS5
- the notes list searches the same way the answer flow does — a query with no
  word in common with a note still finds it, each result says which half found
  it, and the marked words come from the passage offsets rather than from a
  second string search
- a search whose storage fails says so, rather than spinning forever on a failed
  provider build that Riverpod reports as a loading state
- a search narrowed to a scope never returns a note outside it
- re-running the embedding pass does not grow the cache
- deleting one note does not invalidate an identical sentence shared with another
- a vector from a different embedding model is not searched
- an answer citing a marker that was never offered is reported as ungrounded,
  in the domain logic *and* in the rendered UI
- a mid-stream provider failure keeps the text that already arrived instead of
  discarding the answer
- a question with no matching passage yields "not in your notes" without ever
  calling the model
- re-running the indexer does not re-embed text that is already cached, even
  when several chunks share it
- loading the sample notebook refuses to mix itself into a notebook that already
  has notes in it
- the default, key-free answerer quotes the right note for questions the sample
  notebook covers, and refuses the ones it does not — asserted through the whole
  chain, not on a component in isolation

Two properties the core tests deliberately pin down, because they are the ones
that quietly break:

- an append to a long note re-embeds only the tail, not the whole note
- a citation with no passage behind it fails validation

The end-to-end test uses a deterministic bag-of-words embedder standing in for a
real model. It validates that the plumbing composes; it does not validate
embedding quality, and it is not presented as doing so.

## Running the web build

The browser has no sqlite3 of its own, so drift on the web needs two files in
`app/web/`: a WebAssembly build of sqlite3 and a worker script. They are
committed (no download step for a fresh clone), pinned to the `drift` version in
`pubspec.lock`:

```bash
cd app
./tool/fetch_web_assets.sh      # verifies the committed copies against SHA-256
flutter run -d chrome
```

Without them the web build **compiles and then throws** when it opens the
database — `drift_flutter` will not guess where they are. That failure looks
like a broken app rather than two missing files, which is why the script and its
checksums exist.

On the web, drift picks the best storage the browser allows and reports its
choice; the app surfaces it in Settings. If a browser offers no persistent
storage, drift falls back to memory and the app says so, rather than implying
notes are saved when they are not.

### URLs, and the one thing a static host must do

The app uses **path** URLs, not `#/…` fragments: `/notes/house` identifies a
screen, not a document. That has one deployment consequence. A deep link is not a
file on disk, so the server has to answer an unknown path with `index.html`. A
development server does this; a plain static host does not, and **GitHub Pages has
no rewrite rule**.

`app/web/404.html` is the fallback for that host: Pages serves it for any path it
cannot find, and it hands the path and its query string back to the app's entry
point, which restores the original location in the address bar before Flutter
boots.

The deploy does not serve the app at the domain root. `deploy-web.yml` builds with
`--base-href "/${repo}/"`, so a shared link arrives as `/<repo>/notes/house`, and a
fallback that sent that request to `/` would hand the browser to the user's *root*
site. A 404 page cannot see where its site is mounted — but it does know the path
that was requested, and the app's routes begin with a vocabulary (`/notes`, `/ask`,
`/settings`), so the mount is everything before the first such segment:
`/synapse/notes/house` has the mount `/synapse/`, and `/notes/house` has `/`. No
repository name is hard-coded, and a root and a sub-path deploy take the same path
through the file.

That mechanism is verified against a local server that really does answer an
unknown path with `404.html` and a 404, mounted at the path the build was made for:
a root-mounted run cannot tell the two deployments apart, so the sub-path case is
the one that decides it. What remains unverified is the deployment: that Pages
serves this file the same way, and that the workflow has produced a URL — both need
the repository public, and neither is claimed until then.

The host suite cannot see a URL. `flutter test --platform chrome` does not
compile, because the database layer reaches `dart:ffi`, which the browser test
harness does not have. So the browser half is verified by building the app and
driving it in headless Chrome over the DevTools Protocol, reading back the tab
title, the address bar, the rendered text and the console:

```bash
cd app
flutter build web --release --base-href "/synapse/"   # the deploy's own shape
node tool/verify_web_url.mjs                # the SPA-fallback harness, at /synapse/
node tool/verify_static_host_fallback.mjs   # the 404.html harness, at /synapse/

# and the root mount, which has to keep working:
flutter build web --release --base-href "/" --output "$PWD/build/web-root"
node tool/verify_static_host_fallback.mjs build/web-root 8912 /
```

`app/test/url_strategy_test.dart` and `app/test/url_title_wiring_test.dart` cover
what a host *can* see — that each destination has a title, that the tab title
composes to `Ask · Synapse`, that a page URL maps to the right route, and that the
app asks the platform for a new title on every navigation. See `app/README.md` for
what each check covers and what is deliberately left to the browser.

## Roadmap

1. ~~**App layer** — Flutter package, drift/SQLite storage with an FTS5 index for
   the keyword half, Riverpod, and the provider ports wired to real
   implementations.~~ **Done** — see [What is here](#what-is-here).
2. ~~**Answers** — streaming generation with the context-only constraint, citation
   validation, and citation tap-through to the source note.~~ **Done** — with the
   caveat that the default answerer is extractive (see the status note above).
3. **Demo deploy** — the sample notebook, the web build and the Pages workflow
   all exist and are verified; what is missing is pushing the repository and
   enabling Pages, so there is a URL to click. The workflow has never run.
4. **Embeddings upgrade** — on-device *neural* embeddings so semantic search works
   with no API key, with the hosted provider behind the same port.
5. ~~**Measured quality** — a retrieval-quality threshold enforced in CI.~~
   **Done for the sample notebook.** Recall@5 and MRR are measured and gated on
   every test run. Still missing: **scale** numbers at 1k / 5k / 20k chunks, which
   need a synthetic corpus rather than nine hand-labelled queries over seven
   notes.

## License

MIT — see [LICENSE](LICENSE).
