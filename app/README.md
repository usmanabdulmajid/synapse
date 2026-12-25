# Synapse app

This is the Flutter application for [Synapse](../README.md). The root README describes the product and its architecture. This guide covers development, generated files, checks, and platform details.

## Requirements

- Flutter 3.47.0 or newer on the stable channel.
- Dart 3.13.2 or newer, included with Flutter.
- Java 17 and the Android SDK for Android builds.
- Xcode for iOS builds.
- Chrome for the web target.

Run `flutter doctor` and resolve the items for the platforms you build.

## Run locally

```bash
flutter pub get
flutter run
```

For Android or iOS, connect a device or start an emulator or simulator. For the web target, verify the committed SQLite runtime files and select Chrome:

```bash
./tool/fetch_web_assets.sh --check
flutter run -d chrome
```

The web build uses `sqlite3.wasm` and `drift_worker.js` from `web/`. The script in `tool/` checks both files against the pinned drift version. It can re-download them during a dependency update. In a clean checkout or CI, use `--check` so mismatches fail instead of being repaired.

To build a release web bundle without Flutter's CDN-hosted runtime assets:

```bash
flutter build web --release --no-web-resources-cdn
```

## Project layout

| Directory | Responsibility |
|---|---|
| `lib/app/` | Router, destinations, URL handling, and the system back rule. This layer wires screens but does not define them. |
| `lib/core/` | Typed results and failures, plus the Markdown to rich-editor projection. |
| `lib/domain/` | Entities, ports, use cases, and pure decision logic. It does not import drift, HTTP, or widgets. |
| `lib/data/` | Drift database, FTS5 queries, embeddings, vector search, HTTP and platform adapters. |
| `lib/presentation/` | Feature-first screens and Riverpod state. |
| `lib/design/` | Theme tokens and shared components. |
| `lib/injection.dart` | The composition root and the only place implementations are bound to ports. |
| `test/` | Repository, widget, accessibility, migration, and golden tests. |

The dependency direction is `presentation` to `domain`, while `data` implements the domain ports. `synapse_core` holds the Flutter-free logic: offset-accurate chunking, word-vector similarity, rank fusion, context preparation, citation validation, and import planning and serialization.

## Data and invariants

The drift schema is version 6. Notes are the source of truth. Passages, the FTS5 table, and the embedding cache are derived. Images are stored as blobs inside the database, up to 8 MiB each.

Some invariants are easy to break:

- A drift table column cannot be named `text`. The chunk content column is `content`.
- The FTS5 table lives in `lib/data/fts.drift`, not in a Dart table class. Drift generates it from the `CREATE VIRTUAL TABLE` statement. `build.yaml` registers the FTS5 module.
- A chunk's `start` and `end` always address the stored note body. Indexed text omits attachment markers and checklist boxes. Do not compute highlights by searching the whole note. Use the passage and its offsets.
- A save replaces only the note's own chunks. Passages recognized from attachments have a different chunk-id shape and must survive a body save.
- Removing an attachment or deleting a note must invalidate the in-memory vector index. The embedding cache is keyed by content hash and is shared between notes.
- Every note write that can produce searchable text requests a re-index. Do not add a write path that skips it.
- Writes return `Result<T>`. A failure crosses layers as a value. Do not throw storage or network exceptions into widgets.
- The answer pipeline validates citation markers only against the context it offered. It does not prove claim support.

## Generated files

These files are committed so a fresh clone can run the tests and the app:

- `lib/data/app_database.g.dart`
- `lib/app/app_router.gr.dart`
- Files generated from `lib/l10n/*.arb`

After changing drift tables, routes, or localization messages, regenerate them:

```bash
dart run build_runner build
flutter gen-l10n
```

Do not edit generated files by hand. Generated code must be committed with the source change. If `lib/data/fts.drift` or the schema changes, tests compare the database against the saved schema snapshots in `test/drift_schemas/`.

## Checks

Run these from `app/`:

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test
```

These run from `packages/synapse_core/`:

```bash
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart test
```

The app suite includes repository tests over an in-memory SQLite database, widget tests, accessibility checks, and golden tests. Golden tests compare rendered output, not correctness. They use the bundled Manrope font and need the same test environment that recorded the reference images. Update them only after an intentional visual change:

```bash
flutter test --tags golden --update-goldens
```

A `golden` tag warning is prevented by `dart_test.yaml`.

## Browser verification

`flutter test --platform chrome` does not compile this app because drift's native database path uses `dart:ffi`. Browser behavior is checked by building the app and driving it in Chrome through the DevTools Protocol:

```bash
flutter build web --release --no-web-resources-cdn --base-href "/synapse/"
node tool/verify_web_url.mjs
node tool/verify_static_host_fallback.mjs
```

`verify_web_url.mjs` serves the build with a single-page-app fallback. `verify_static_host_fallback.mjs` serves the same build the way a static host does, with `404.html` for unknown paths. Both check navigation, titles, rendered text, and the browser console. See the scripts for their arguments and for a root-mounted build check.

## Platform details

### Android and iOS

- The app requests the internet permission for optional hosted answers.
- Android app data backup and device transfer are disabled in the manifest. The web target is not covered by that setting.
- The Android release build uses the debug signing key for local `flutter run --release`. Create a protected release keystore before distributing a store build.
- The local database stays inside the application's data directory.
- Image picking needs photo-library access. A refusal is shown as a permission failure.

### Web

- Notes use drift's browser storage. Settings reports the mode chosen by drift. If only in-memory storage is available, the UI warns that notes will not survive a closed tab.
- The API key is stored in session storage, not local storage. It lasts until the tab closes. Any script on the same origin can read it.
- The production build uses `--no-web-resources-cdn`, so the Flutter runtime does not fetch from Google's CDN.
- Image text recognition is not available. The app says so in the attachment UI.
- Export downloads a file. Import uses the browser file chooser. The "import the last export" shortcut is unavailable because a page cannot enumerate the download folder.

### Device-only behavior

Host tests cannot open the platform file picker or share sheet and cannot run ML Kit or a real keyboard. They inject these capabilities through ports. Before releasing a change to one of these paths, test it on a real device. Record the device, OS version, and steps in the pull request.

## Localization

English is the source locale in `lib/l10n/app_en.arb`. Each other supported locale has a matching ARB file. Keep placeholder names and plural syntax intact. Run `flutter gen-l10n` after editing. Tests check that every locale carries every key and that generated delegates match the ARB files.

## License

The app is part of Synapse and is licensed under the repository's [MIT License](../LICENSE). Bundled third-party assets and services have separate terms in [THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md).
