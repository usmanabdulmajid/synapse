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

## Layout

| Directory | Contents |
|---|---|
| `lib/core/` | `Failure` hierarchy and `Result<T>` — the typed error contract |
| `lib/domain/` | Entities and the ports (`NoteRepository`, `EmbeddingProvider`, `LlmProvider`, `SecretStore`) |
| `lib/data/` | drift schema and queries, FTS5 keyword search, embedding cache, repository implementation, provider adapters |
| `lib/presentation/` | Riverpod providers and the screens |
| `lib/data/sample_notebook.dart` | The curated demo notebook: hand-written so specific retrieval behaviour is demonstrable |
| `lib/presentation/startup_providers.dart` | Runs startup seeding on the web demo, and refreshes the list once it lands |
| `tool/` | Helper scripts (web asset verification) |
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
