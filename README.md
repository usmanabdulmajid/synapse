<div align="center">

<img src="app/tool/launcher_icons/synapse-icon.svg" alt="Synapse app icon with a folded note and spark badge" width="128">

# Synapse

A local-first notebook with hybrid word search, cited answers, and optional hosted generation.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

</div>

Synapse is a Flutter application for writing notes, searching them, and asking questions about them. It runs on Android, iOS, and the web. The notebook stays on your device and needs no account. Search and answers work without a network. You can optionally add a Groq API key to use a hosted model for answer generation.

## Screenshots

<table>
  <tr>
    <td align="center" width="50%">
      <img src="screenshots/notes-library.png" alt="Synapse notes library showing seven sample notes as colored paper cards" width="280"><br>
      <sub>Notes library</sub>
    </td>
    <td align="center" width="50%">
      <img src="screenshots/foldable-card.png" alt="A note card folded at the corner to reveal delete and share action buttons" width="280"><br>
      <sub>Fold a card corner to reveal quick actions</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="screenshots/note-editor.png" alt="Synapse note editor showing the Coffee at home note on peach paper" width="280"><br>
      <sub>Note editor</sub>
    </td>
    <td align="center" width="50%">
      <img src="screenshots/hybrid-search.png" alt="Search results for espresso with highlighted matches and ranking labels" width="280"><br>
      <sub>Hybrid search</sub>
    </td>
  </tr>
  <tr>
    <td align="center" colspan="2">
      <img src="screenshots/cited-answer.png" alt="Ask screen showing a cited local answer about green tea from the Tea temperatures note" width="280"><br>
      <sub>Local answer with a cited source</sub>
    </td>
  </tr>
</table>

## Key features

| Feature | What it does | Platforms |
|---|---|---|
| Notes and rich editor | Create, edit, and delete notes. Format headings, bold and italic text, inline code, bullets, numbered lists, and checklists. Add tags and a paper color. Notes remain canonical Markdown. | Android, iOS, web |
| Images | Attach PNG, JPEG, GIF, or WebP files up to 8 MiB. Images are stored in the local database and appear inline in the editor. | Android, iOS, web |
| Text recognition | Recognise text in an attached image on the device and make that text searchable. Open an image citation to see the image and the cited text. | Android, iOS |
| Hybrid search | Combine SQLite FTS5 keyword ranking with a 512-dimensional word-vector ranking. Fuse the two ordered lists with reciprocal rank fusion. Narrow a search to a tag. | Android, iOS, web |
| Local answers | Extract one matching sentence from retrieved passages and cite it. This works with no key and no network. | Android, iOS, web |
| Hosted answers | Send your question and selected passages to Groq for a written answer. Answer generation is optional and can be switched off while a key stays saved. | Android, iOS, web |
| Related notes | Rank notes by cosine similarity between their stored word vectors. | Android, iOS, web |
| Notebook transfer | Export a plain-text `.synapse.md` file. Import adds new notes, skips identical notes, and asks you to keep or replace each conflicting note. | Android, iOS, web |

The editor handles a defined Markdown subset. A note that uses unsupported syntax opens in a plain-text editor and is saved without rewriting its bytes. The app localizes its interface into Arabic, Chinese, English, French, German, Japanese, Portuguese, Spanish, and Swahili. Search and local answer generation are built and evaluated around English text.

## How Synapse works

Synapse separates pure retrieval logic from the app and its platform services. The `packages/synapse_core` package has no Flutter dependency. It owns chunking, vector similarity, rank fusion, context preparation, citation validation, evaluation metrics, and the portable notebook format. The Flutter app owns screens, Riverpod state, drift storage, platform adapters, and dependency wiring.

```mermaid
flowchart LR
    UI[Flutter screens] --> State[Riverpod providers and use cases]
    State --> Ports[Domain ports and entities]
    Ports --> Local[Drift repository and vector index]
    Ports --> Platform[File, share, image, OCR adapters]
    Ports --> Core[synapse_core]
    Local --> DB[(SQLite with FTS5)]
    State -->|optional: key and switch enabled| Groq[Groq API]
```

The composition root is [`app/lib/injection.dart`](app/lib/injection.dart). Screens depend on interfaces in [`app/lib/domain/`](app/lib/domain), not on drift or platform packages. Persistence returns typed `Result` values instead of throwing across the boundary.

### Ingestion and indexing

Notes are stored as Markdown. Saving a note in [`TextChunker`](packages/synapse_core/lib/src/chunking/chunker.dart) groups text into passages at sentence and paragraph boundaries. Adjacent passages overlap by up to 200 characters when a boundary unit fits that window. Every passage keeps its exact UTF-16 source offsets. Indexed text omits attachment markers and checklist boxes, while those offsets still address the stored Markdown.

The app writes each passage to SQLite. It also inserts a copy into the FTS5 virtual table and queues missing vector embeddings. An embedding is cached by its content hash and provider id. Editing a note invalidates the in-memory vector index. The background indexer embeds the new passages and reloads the index.

### Search and retrieval

Search has two rankings:

1. SQLite FTS5 scores matching passages with BM25. The query tokenizer accepts ASCII words and makes only the final token a prefix match.
2. A deterministic local embedder converts word tokens into a normalized 512-dimensional vector. It hashes each token into a bucket with a signed contribution, applies sublinear term weighting, and compares vectors by cosine similarity.

The two scores have different scales, so the app fuses their ordered IDs with reciprocal rank fusion. The default constant is `k = 60`. When a tag scope is set, the scope is applied inside both retrievers before the result limit. Notes-list search asks for up to 30 passages. The answer flow asks for up to 8.

The default vector is a lexical hashing scheme. It captures shared words and token frequency, not meaning. A query that uses different vocabulary can miss a relevant note. The `EmbeddingProvider` interface and repository code allow another provider, but this release ships only the local hash embedder.

### Question answering and citations

The answer flow retrieves passages, packs whole passages into a context with an estimated 2,000-token budget, and numbers them `[1]`, `[2]`, and so on. It never truncates a passage to fit.

Without a key, or with answer generation switched off, the extractive answerer selects one sentence by word overlap and returns it with a citation. With answer generation on and a Groq key saved, the app streams a reply from `openai/gpt-oss-120b` at `https://api.groq.com/openai/v1`.

After generation, Synapse extracts numeric citation markers and checks them against the passages that were offered. An unknown marker produces an ungrounded verdict. A reply with no valid citation is marked uncited. The exact reply `NOT_IN_NOTES` is treated as a refusal. Clicking a citation opens the note at the cited passage, or opens the image viewer with the cited recognized text for an image citation.

Citation validation checks reference integrity. It does not prove that a claim is supported by the cited passage. A model can still make an unsupported claim, so the source link remains the check a reader must perform.

## Data, privacy, and security

Synapse stores notes, tags, passages, images, embeddings, and search rows in a local SQLite database managed by drift. The app has no account and no Synapse analytics service. The Android manifest disables application backup and device-to-device transfer for app data. Exported notebook files contain full note text and tags in plain text, so protect them like the notes themselves.

On the web, drift runs SQLite through WebAssembly and browser storage. Settings reports which browser storage mode the app received. If the browser provides only in-memory storage, the app warns that notes will disappear when the tab closes.

The Groq key is stored on the device. Android uses platform secure storage backed by the Android Keystore, and iOS uses the Keychain with `first_unlock_this_device` accessibility. On the web, the key is kept in session storage and is readable by any script running on that page. It is removed when the tab closes. The app does not claim that browser storage protects a key from the page itself. Use a restricted key, or no key, on a web deployment.

When hosted answer generation is on and a key is saved, Synapse sends the question, the selected passages (which can include text recognized from an image), and the key to Groq. It does not send image bytes, note titles, tags, or the rest of the notebook in that request. Groq also receives normal connection metadata such as an IP address. With no key, or with the switch off, search and answers stay local.

Text recognition on Android and iOS uses Google ML Kit. Google states that the image and recognized text remain on the device, and ML Kit may send usage and performance metrics to Google. The web build has no text recognition.

The web build bundles its Flutter runtime, but the browser engine can request fallback glyphs from `fonts.gstatic.com` when the bundled Latin font lacks a character. This can happen in the Arabic, Chinese, or Japanese interface. A fully offline web deployment needs self-hosted fonts for every supported script.

The Android release build uses the debug signing key for local installation. Produce and protect a release key before distributing a signed APK or publishing to an app store.

See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for bundled assets and services that are not covered by Synapse's MIT license.

## Supported platforms and limits

| Platform | Minimum | Notes |
|---|---|---|
| Android | API 24 (Android 7.0) | Text recognition, share sheet, and system file chooser are available. Release signing needs your own key. |
| iOS | 15.5 | Text recognition and platform share and file pickers are available. |
| Web | A modern browser with WebAssembly and Workers | No text recognition. The key lasts for the browser session. Storage can fall back to memory, and the UI says so. |

The project does not build Linux, macOS, or Windows applications. No hosted web demo is linked by this README.

Known limits:

- The default vector search does not understand synonyms or paraphrase. It ranks shared words.
- The local answerer returns one extracted sentence. It can miss the best sentence.
- Citation validation checks marker references, not whether a claim is true or supported.
- Image exports name images and count them but do not include image bytes. Page colors are not exported. Imported text keeps image markers even though the image bytes are absent.
- Imported notes are written one at a time. A storage failure can leave an import partly applied.
- The rich editor supports a Markdown subset. Unsupported syntax uses a plain-text fallback.
- The interface is localized, but retrieval and extractive answers have been tested only with English content.
- The Android release build is not signed for store distribution.

## Requirements and installation

You need:

- Flutter 3.47.0 or newer on the stable channel.
- Dart 3.13.2 or newer. Flutter includes a compatible Dart SDK.
- For Android: Android SDK and Java 17.
- For iOS: Xcode with an iOS 15.5 or newer deployment target.
- For web: Chrome, or another browser with WebAssembly and Workers.

Run `flutter doctor` and resolve any missing toolchain items for your target.

```bash
git clone https://github.com/usmanabdulmajid/synapse.git
cd synapse/app
flutter pub get
flutter run
```

For the web target, the database runtime files are committed. Verify them before running Chrome:

```bash
./tool/fetch_web_assets.sh --check
flutter run -d chrome
```

To create a web release build that does not fetch Flutter runtime assets from a CDN, run:

```bash
flutter build web --release --no-web-resources-cdn
```

Open Settings, then Answer generation, to add a Groq key. Leave the key empty to use local extractive answers.

## Development

The two packages have separate checks.

```bash
cd packages/synapse_core
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart test
```

```bash
cd app
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test
```

Run a golden-only pass with `flutter test --tags golden`. Update goldens only after an intentional visual change:

```bash
flutter test --tags golden --update-goldens
```

Generated files are committed. After changing drift tables, routes, or localization source files, regenerate and commit the output:

```bash
cd app
dart run build_runner build
flutter gen-l10n
```

Browser checks use a built web application:

```bash
flutter build web --release --no-web-resources-cdn --base-href "/synapse/"
node tool/verify_web_url.mjs
node tool/verify_static_host_fallback.mjs
```

The browser harnesses in [`app/tool`](app/tool) drive Chrome through the DevTools Protocol. Browser behavior is not covered by `flutter test --platform chrome` because the storage layer uses native libraries in the test host. See [`app/README.md`](app/README.md) for app-specific data invariants and platform notes.

## Project structure

| Path | Contents |
|---|---|
| [`app/`](app) | Flutter application for Android, iOS, and web. |
| [`app/lib/core/`](app/lib/core) | Result and failure types, and the Markdown to rich-editor projection. |
| [`app/lib/domain/`](app/lib/domain) | Entities, ports, use cases, import planning, and question answering. |
| [`app/lib/data/`](app/lib/data) | Drift database, FTS5 queries, vector index, embedder, HTTP provider, and platform adapters. |
| [`app/lib/presentation/`](app/lib/presentation) | Feature-first screens and state for notes, editor, ask, settings, and shell. |
| [`app/lib/design/`](app/lib/design) | Theme tokens and shared components. |
| [`packages/synapse_core/`](packages/synapse_core) | Pure-Dart chunking, retrieval, citations, evaluation, and portable format. |
| [`app/test/`](app/test) | Repository, widget, accessibility, migration, and golden tests. |
| [`packages/synapse_core/test/`](packages/synapse_core/test) | Unit tests for the pure core. |

## Contributing

Issues and pull requests are welcome. For a large change, open an issue first so the scope and the trade-offs can be discussed.

Report security-sensitive findings through [GitHub's private vulnerability reporting](https://github.com/usmanabdulmajid/synapse/security/advisories/new), not in a public issue.

## License

Synapse is released under the [MIT License](LICENSE). Bundled animated icons, ML Kit resources, fonts, and database runtime files have separate terms documented in [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).
