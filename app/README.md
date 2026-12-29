# Synapse app

This is the Flutter application for [Synapse](../README.md). The root README covers setup, commands, and product architecture. This guide records app-specific invariants and platform behavior.

## Data invariants

The drift schema is version 6. Notes are the source of truth. Passages, the FTS5 table, and the embedding cache are derived. Images are stored as blobs in the database, up to 8 MiB each.

- A drift table column cannot be named `text`. The chunk content column is `content`.
- The FTS5 table lives in `lib/data/fts.drift`, not in a Dart table class. Drift generates it from the `CREATE VIRTUAL TABLE` statement. `build.yaml` registers the FTS5 module.
- A chunk's `start` and `end` always address the stored note body. Indexed text omits attachment markers and checklist boxes. Use the passage and its offsets for highlights.
- A save replaces only the note's own chunks. Passages recognized from attachments have a different chunk-id shape and must survive a body save.
- Removing an attachment or deleting a note must invalidate the in-memory vector index. The embedding cache is keyed by content hash and is shared between notes.
- Every note write that can produce searchable text requests a re-index. Do not add a write path that skips it.
- Writes return `Result<T>`. A failure crosses layers as a value. Do not throw storage or network exceptions into widgets.
- The answer pipeline validates citation markers only against the context it offered. It does not prove claim support.

## Generated files

The committed generated files are `lib/data/app_database.g.dart`, `lib/app/app_router.gr.dart`, and the files generated from `lib/l10n/*.arb`. Regenerate them with the commands in the root README after changing drift tables, routes, or localization messages. Do not edit generated files by hand. If the schema changes, tests compare the database against the snapshots in `test/drift_schemas/`.

Run `python3 tool/launcher_icons/generate_launcher_icons.py` on macOS with Pillow installed to regenerate the launcher icons from `tool/launcher_icons/synapse-icon.svg`. Commit the generated iOS and Android files. Do not edit the generated icons by hand.

## Browser verification

`flutter test --platform chrome` does not compile this app because drift's native database path uses `dart:ffi`. The browser harnesses in `tool/` build the app and drive Chrome through the DevTools Protocol. Both check navigation, titles, rendered text, and the browser console. The root README lists the commands.

`verify_web_url.mjs` serves the build with a single-page-app fallback. `verify_static_host_fallback.mjs` serves the same build with `404.html` for unknown paths. See the scripts for their arguments and the root-mounted build check.

## Device-only behavior

Host tests inject the file picker, share sheet, ML Kit, and keyboard through ports. Test changes to those paths on a device. Record the device, OS version, and steps in the pull request.

## Localization

English is the source locale in `lib/l10n/app_en.arb`. Each other supported locale has a matching ARB file. Keep placeholder names and plural syntax intact. Run `flutter gen-l10n` after editing. Tests check that every locale carries every key and that the generated delegates match the ARB files.
