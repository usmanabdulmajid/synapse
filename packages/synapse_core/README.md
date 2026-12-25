# synapse_core

Pure-Dart logic for Synapse. This package has no Flutter dependency and is tested without a widget harness.

## Modules

| Module | Responsibility |
|---|---|
| `src/chunking/` | Split text at sentence and paragraph boundaries while keeping exact source offsets. |
| `src/retrieval/` | Word-vector similarity, exact vector search, reciprocal rank fusion, related-note ranking, and query term marking. |
| `src/context/` | Pack ranked passages into a numbered, budgeted answer context. |
| `src/citations/` | Extract numeric markers and validate them against retrieved passages. |
| `src/answers/` | Build the grounded prompt and validate a model reply. |
| `src/portable/` | Read and write the plain-text notebook export and plan conflict-aware imports. |
| `src/markdown/` | Parse the supported Markdown subset, project it for the editor, and build note previews. |

The app depends on this package by path from `app/pubspec.yaml`.

## Checks

From this directory:

```bash
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart test
```

## Offsets and indexed text

`TextChunk.start` and `TextChunk.end` always address the original note body. `TextChunk.text` can omit attachment markers and checklist boxes. A consumer must not assume those two strings are always identical.

## License

This package is part of Synapse and is licensed under the repository's [MIT License](../../LICENSE).
