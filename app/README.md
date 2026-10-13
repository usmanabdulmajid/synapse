# synapse_app

The Flutter application layer for [Synapse](../README.md). See the repository
README for what the project is; this file is just how to run and test the app.

## Running

```bash
flutter pub get
flutter run          # android / ios
flutter run -d chrome
```

## Tests and gates

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test
```

### Golden tests

`test/component_golden_test.dart` records the note card and the citation chip,
and `test/answer_panel_golden_test.dart` records the answer panel's four states
the UI must keep distinct — cited, uncited, ungrounded and the refusal — each in
light and dark. They run as part of `flutter test`, so a layout regression fails
the ordinary gate. After an intended layout change, re-record them:

```bash
flutter test --tags golden --update-goldens
```

Roboto is bundled under `test/fonts/` and loaded explicitly in the test. This is
not optional: the test engine has no system fonts, and without it every glyph
renders as a filled box, which makes the golden useless for spotting a text
layout bug. The golden images themselves are committed under `test/goldens/`.

`app/lib/data/app_database.g.dart` is drift's generated code and **is** committed,
so a fresh clone can run `flutter test` without a code-generation step. After
changing `lib/data/tables.dart` or `lib/data/fts.drift`, regenerate it:

```bash
dart run build_runner build
```

The generated file must be committed alongside the schema change, or the build
will not compile.

## Web

The web build needs `sqlite3.wasm` and `drift_worker.js` in `web/`. Both are
committed and pinned to the `drift` version in `pubspec.lock`:

```bash
./tool/fetch_web_assets.sh      # verify (re-downloads on checksum mismatch)
flutter run -d chrome
```

Without them the web build compiles and then throws on the first database query,
because a browser has no sqlite3 of its own and `drift_flutter` will not guess
where the module is. Drift reports which browser storage it settled on; the app
shows it under Settings, and warns if the browser offered only in-memory storage.

### URLs, reload and share

Every destination is a real path — `/notes`, `/notes/<id>`, `/ask`, `/settings` —
rather than a `#/…` fragment. `useShareableUrls()` in `lib/app/url_strategy.dart`
selects the path strategy, and `main` reads the browser's own URL through
`initialLocationFor` so a cold load of a deep link opens that screen instead of
falling back to the notes list. The router's delegate reports every settled
location, and each one sets the tab title from `pageTitleFor`, so the tab reads
`Ask · Synapse` rather than the package name.

Consequences worth knowing before you deploy:

- **A static host serves `404.html` for a path that is not a file, so the fallback
  is what makes a deep link work there.** `flutter run -d chrome` serves
  `index.html` for an unknown path; a plain static host does not, and GitHub Pages
  in particular has no rewrite rule. `web/404.html` is that fallback: it reads the
  path and query the request carried, navigates to the entry point with both in
  parameters, and the small inline script in `web/index.html` puts the original
  location back with `history.replaceState` before Flutter boots, so the shared
  link still reads as the screen it opens.
- **That fallback is verified against a local static server, not against Pages.**
  `tool/verify_static_host_fallback.mjs` serves the build at the mount its
  `<base href>` names, with no rewrite rule — unknown path means `404.html` and
  HTTP 404 — so the fallback is the thing that runs, at the path it is actually
  deployed at. It cannot verify that Pages is configured to serve `404.html`, or
  that the deploy has ever run: that is unverified until the repository is public
  and the Pages workflow has produced a URL.
- **It derives where the site is mounted, because a 404 page cannot be told.**
  `deploy-web.yml` builds with `--base-href "/${repo}/"`, so Pages answers
  `/synapse/notes/house`, and a fallback that sent that request to `/` would hand
  the browser to the user's *root* site — a different site, or none. The page does
  know the path that was requested, and the app's routes begin with a vocabulary
  (`/notes`, `/ask`, `/settings`), so the mount is everything before the first
  such segment: `/synapse/notes/house` is mounted at `/synapse/`, `/notes/house`
  at `/`. No repository name is written down. A path with no route segment — a
  missing asset, or a link the app does not know — falls back to the directory it
  sits in, and an entry-point request (`/`, `…/index.html`) reports that the app
  is missing rather than redirecting to itself forever. The one ambiguity left is
  a site directory named after a route.
- **The title follows the destination; the description does not.** A crawler that
  unfurls a link never runs the app, so `web/index.html` carries the description
  and Open Graph tags that say what the app is.

#### What is checked where

The host suite covers the decisions, not the browser. `test/url_strategy_test.dart`
asserts, with no widget, that every destination has a display name, that
`pageTitleFor` composes `Ask · Synapse`, and that `initialLocationFor` turns a
page URL into the right route. `test/url_title_wiring_test.dart` asserts the half
a pure function cannot reach: that the app asks the platform for a new title on
every navigation, by capturing the outgoing method call, and that a null initial
location opens the platform's location rather than a hardcoded default.

`flutter test --platform chrome` is **not** an option — the database layer reaches
`dart:ffi`, which does not exist on the web in the test harness. So the browser
half is checked by driving the built app in headless Chrome over the DevTools
Protocol and reading back the tab title, the address bar, the rendered text and
the console:

```bash
flutter build web --release --base-href "/synapse/"   # the deploy's own shape
node tool/verify_web_url.mjs        # serves build/web at /synapse/, with the SPA fallback
```

It checks, per run: a cold load of each destination opens it and titles the tab;
each screen renders its own text; an unknown deep link lands on the notes list; a
reload keeps the screen; the browser's back and forward move the app; and no page
logs an uncaught exception. That command is the evidence for this section.

That harness serves the build with a **rewriting** server, which answers an
unknown path with `index.html`. A static host does not, so the fallback is checked
by a second command that serves the same build the other way:

```bash
node tool/verify_static_host_fallback.mjs   # 404.html + HTTP 404, at /synapse/
```

It asserts the premise first — that an unknown path **under the mount the build
was made for** really was answered with `404.html`, HTTP 404 and the bytes
committed under `web/`, so the run can neither silently become the rewriting
harness nor quietly be a root-mounted one — then loads `/ask`,
`/notes/<id>?start=10&end=20` and `/settings` through it and reads back the whole
address bar (mount included), the tab title and the rendered text, plus a clean
console. It also checks that the fallback never asked for anything at the site
root, and, with the entry point withheld from the same build, that a deployment
missing its `index.html` says so once instead of redirecting forever. Thirteen
checks at `/synapse/`.

The mount is read out of the build rather than assumed, so a root deploy is the
same harness pointed at a root build — and it has to keep passing, or the fix for
the sub-path would be a trade of one deploy for the other:

```bash
flutter build web --release --base-href "/" --output "$PWD/build/web-root"
node tool/verify_static_host_fallback.mjs build/web-root 8912 /
```

Both harnesses take that mount as their third argument; `node tool/verify_web_url.mjs
build/web-root 8898 /` is the same root check for the rewriting server. What the
deploy still leaves to a real Pages run — that Pages serves `404.html` at all, and
that the workflow has produced a URL — is unverified until the repository is
public, and both ticket reports say so.

## Layout

| Directory | Contents |
|---|---|
| `lib/core/` | `Failure` hierarchy and `Result<T>` — the typed error contract |
| `lib/domain/` | Entities and the ports (`NoteRepository`, `EmbeddingProvider`, `LlmProvider`, `SecretStore`) |
| `lib/data/` | drift schema and queries, FTS5 keyword search, embedding cache, repository implementation, provider adapters |
| `lib/presentation/` | Riverpod providers and the screens |
| `lib/data/sample_notebook.dart` | The curated demo notebook: hand-written so specific retrieval behaviour is demonstrable |
| `lib/presentation/startup_providers.dart` | Runs startup seeding on the web demo, and refreshes the list once it lands |
| `tool/` | Helper scripts: web asset verification, and the two browser harnesses (`verify_web_url.mjs` with the SPA fallback, `verify_static_host_fallback.mjs` with the 404 fallback) |
| `lib/injection.dart` | The only place implementations are bound to ports |
| `test/` | Tests against a real in-memory SQLite |

### Two non-obvious constraints

1. **A drift column must not be named `text`.** `Table` declares a `text()` column
   builder, so a column called `text` shadows it and drift's generator fails with
   an internal cast error. The chunk text column is called `content` for this
   reason.
2. **The FTS5 table lives in `lib/data/fts.drift`, not in a Dart class.** Drift
   only recognises a virtual table from `CREATE VIRTUAL TABLE` SQL, and
   `build.yaml` must register the `fts5` module or the table is silently dropped
   from the generated schema.
