# Third-party notices

The MIT license in [LICENSE](LICENSE) covers Synapse's own source and documentation. The following bundled components keep their own terms. They are not relicensed by Synapse.

## Manrope font

Files: `app/assets/fonts/Manrope-*.ttf`

Manrope is licensed under the SIL Open Font License, Version 1.1. The full license text is in [`app/assets/fonts/LICENSE-Manrope-OFL.txt`](app/assets/fonts/LICENSE-Manrope-OFL.txt). It is also declared as an app asset so the license travels with the font files in a web or native build.

Source: <https://github.com/google/fonts/tree/main/ofl/manrope>

## Lordicon animated icons

Files:

- `app/assets/animations/trash_lottie.json` (`system-outline-185-trash-bin`)
- `app/assets/animations/share_lottie.json` (`doodle-black-192-share-arrow`)

Animated icons by [Lordicon](https://lordicon.com/) are not covered by Synapse's MIT license. The free Lordicon license requires attribution and is based on [Creative Commons Attribution-NoDerivatives 4.0 International](https://creativecommons.org/licenses/by-nd/4.0/). The icon files are distributed unmodified. See [Lordicon's open-source guidance](https://lordicon.com/docs/license/open-source) and [license terms](https://lordicon.com/licenses).

The Trash Bin icon page is <https://lordicon.com/icons/system/outline/185-trash-bin>.

## Google ML Kit text recognition

Files: the Google ML Kit plugins and the OCR model bundle under `app/ios/Runner/LatinOCRResources.bundle`, and the Android ML Kit dependency resolved from `app/pubspec.lock`.

Google ML Kit and its model resources are governed by the [Google APIs Terms of Service](https://developers.google.com/terms) and the [Google ML Kit Terms](https://developers.google.com/ml-kit/terms). They are not covered by Synapse's MIT license. The ML Kit terms include the terms for its machine-learning models. Review those terms before redistributing a modified application that includes the model resources.

## SQLite runtime for the web

Files: `app/web/sqlite3.wasm` and `app/web/drift_worker.js`

These files come from the drift release pinned in `app/tool/fetch_web_assets.sh`.

- Drift is licensed under the MIT License. Copyright (c) 2021 Simon Binder. Source: <https://github.com/simolus3/drift>.
- The `sqlite3` Dart package is licensed under the MIT License. Copyright (c) 2020 Simon Binder. Source: <https://github.com/simolus3/sqlite3.dart>. The SQLite library itself is in the public domain. See <https://www.sqlite.org/copyright.html>.

## Other dependencies

Other Dart and Flutter packages are used through `pub` and retain the licenses in their package distributions. Flutter's build step collects their license texts in the application's generated `NOTICES` asset. Those notices are included in the built app.
