# synapse_app

The Flutter application layer for [Synapse](../README.md). The repository README
owns the product story; the [tracker](../plan/README.md) owns the test levels, the
counts the gate reports and the floors. This file owns how to run and test the
app, where a feature lives, and what cannot be verified on a host.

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

What each level covers, the counts the gate reports and the floors are in the
[tracker](../plan/README.md).

### Golden tests

`test/component_golden_test.dart` records the note card and the citation chip,
and `test/answer_panel_golden_test.dart` records the answer panel's four states
the UI must keep distinct — cited, uncited, ungrounded and the refusal — each in
light and dark. They run in the default `flutter test` as well, not only under
their tag, so a layout regression fails the ordinary gate. After an intended
layout change, re-record them:

```bash
flutter test --tags golden --update-goldens
```

`test/support/golden_support.dart` loads every family `pubspec.yaml` declares, by
reading the build's own `FontManifest.json` rather than naming a family and a
path. This is not optional: the test engine has no system fonts, and a family
that is declared but not loaded renders every glyph as a filled box, which makes
the golden useless for spotting a text layout bug. Reading the manifest is what
stops the loader and the declaration drifting apart — a family missing from the
manifest is one the app does not bundle, and it stays a box in the image rather
than being quietly substituted for. The golden images themselves are committed
under `test/goldens/`.

`app/lib/data/app_database.g.dart` is drift's generated code and **is** committed,
so a fresh clone can run `flutter test` without a code-generation step. After
changing `lib/data/tables.dart` or `lib/data/fts.drift`, regenerate it:

```bash
dart run build_runner build
```

The generated file must be committed alongside the schema change, or the build
will not compile.

## Type and icons

**Text is Manrope, bundled; the glyphs are Lucide.** Text used to be the platform's own — Roboto on
Android, the system face on iOS — and the icons were Flutter's built-in Material set, 34 distinct
glyphs. Neither is true now, and nothing is fetched at runtime: the web demo is a portfolio link and
has to draw its own type with no network dependency and no flash of a fallback face.

**The type.** Four static instances — regular 400, medium 500, semi-bold 600 and bold 700 — are
committed in `assets/fonts/` with the OFL licence beside them, declared one entry per weight under
`flutter: fonts:` as the family `Manrope`, and set on the theme in `lib/design/synapse_theme.dart`
rather than in any widget. Four is the direction's "few weights, few sizes"; a fifth would be
indecision, and the type ladder in `SynapseTypeScale` uses two of them. Where each file came from,
and its SHA-256, is in the table below.

**The glyphs.** `flutter_lucide: ^1.56.0` replaces Material, and the mapping is a judgement rather
than a rename: Lucide is a stroke set, so Material's filled/outlined pairs — `notes`/`notes_outlined`,
`forum`/`forum_outlined`, `settings`/`settings_outlined`, `visibility`/`visibility_off` — collapse to
one stroke glyph each, and the `NavigationBar`'s own selection indicator carries the state the filled
twin used to. How much of each set is in use is a grep, not a memory:

```bash
# Material glyphs left in code, the two comments about the framework's own aside: 0
grep -rnE '(^|[^A-Za-z_])Icons\.[a-z_]' lib/ | grep -vE ':[0-9]+: *(//|\*)' | wc -l   # 0
# Distinct Lucide glyphs the app names: 32
grep -rho "LucideIcons\.[a-z_]*" lib/ | sort -u | wc -l                               # 32
```

Two of the 34 were never in our source at all, and no grep over `lib/` could find them because the
**framework** supplies them: the editor's app bar inherited a `BackButton`, which draws
`Icons.arrow_back`, and `DropdownButtonFormField` draws `Icons.arrow_drop_down` when it is given no
icon. Both are now supplied by the app — a Lucide `arrow_left` leading control that keeps
`MaterialLocalizations`' own back tooltip and `Navigator.maybePop`, and a Lucide `chevron_down` as the
dropdown's `icon:` — so the set is Lucide end to end. `test/type_and_icons_test.dart` fails on the
next `Icons.` that appears in `lib/`, which is what keeps that true rather than remembered.

**`uses-material-design` stays `true`, at a measured cost of 7,736 bytes.** The brief asked whether it
could go once nothing uses Material icons. It was set to `false` and built: that removes
`MaterialIcons-Regular.otf` from `build/web/assets/` and takes the asset tree from 1,820,696 to
1,812,879 bytes, and changes `main.dart.js` by nothing at all. The price is two warnings, one of them
the icon tree-shaker's own `Expected to find fonts for (MaterialIcons, …)` — the framework saying it
still holds `const IconData` values for glyphs it may draw, which is the blank box this change exists
to prevent — and `flutter_lucide` declares `uses-material-design: true` in its own pubspec, so `false`
is not even a settled state. 7,736 bytes buys the framework's own affordances a font to draw with;
the tree-shaken subset is what remains, not the 1.6 MB file, and it is in the web numbers below.

**Where the files came from.** Verified rather than trusted — the weight is the font's own
`OS/2.usWeightClass`, the file is a static instance (`fvar` absent), and the SHA-256 is of the bytes
committed here. The URLs are Google Fonts' CSS API (`fonts.googleapis.com/css2?family=Manrope:wght@…`)
resolved to the v20 files it serves to a client that does not accept WOFF2:

| File | Weight | Bytes | SHA-256 |
|---|---|---|---|
| `assets/fonts/Manrope-Regular.ttf` | 400 | 94,972 | `a13d9b41b0a471ce58f0e46d377fa3cc76615e4632c3b15eb397caadf7a13f0a` |
| `assets/fonts/Manrope-Medium.ttf` | 500 | 95,060 | `f433e5d333be1128d8ec8a28b8aadd0314d10e14e4105406076666bc830fc15d` |
| `assets/fonts/Manrope-SemiBold.ttf` | 600 | 95,096 | `6bad1a774228464cc88b8b0271555b266f7a3c64a7bedf15e165fdab4f6ac0ce` |
| `assets/fonts/Manrope-Bold.ttf` | 700 | 94,928 | `b9584e099e0e7f1e1e914c3037aabb9010c50346a3ce8df5eeeeecc0563044d8` |

`assets/fonts/LICENSE-Manrope-OFL.txt` is the OFL 1.1 text Manrope ships with, from
`github.com/google/fonts/blob/main/ofl/manrope/OFL.txt`; it names the Manrope Project Authors, and
its own SHA-256 is `58172e0c0fac2cda8a37b348164bb55e44b0e69051e557e92b1d3f6910141f7b`.

**What it costs in the browser.** Measured with the commands below, on the build before this change
(commit `c9830c2`) and after it:

| | Before | After | Change |
|---|---|---|---|
| `build/web/main.dart.js` | 3,286,067 B | 3,286,377 B | +310 B |
| `build/web/assets/` (14 files after) | 3,420,074 B | 1,820,696 B | −1,599,378 B (−47%) |
| the family in the build | no font bundled; Roboto and MaterialIcons in `test/fonts/` shipped too | Manrope, four weights (380,056 B), plus Lucide tree-shaken to 11,660 B and MaterialIcons to 7,736 B | — |

`main.dart.js` moves by 310 bytes because the type is an asset and not code: the four faces load from
`assets/fonts/`, the Lucide font is tree-shaken from 917,804 to 11,660 bytes — its `IconData` values
are `const`, which is what makes that possible — and `build/web/assets/FontManifest.json` carries
`Manrope` with its four weights and `packages/flutter_lucide/lucide`. Nothing in the build requests
Manrope over the network: the one `fonts.gstatic.com` URL in `main.dart.js` is the engine's own
fallback-font base for glyphs no bundled family covers, not a request for the app's type.

```bash
flutter build web --release
wc -c < build/web/main.dart.js                       # 3286377
python3 -c "import os; print(sum(os.path.getsize(os.path.join(r, f)) \
  for r, _, fs in os.walk('build/web/assets') for f in fs))"    # 1820696
ls build/web/assets/assets/fonts/                    # Manrope-Regular/Medium/SemiBold/Bold.ttf
python3 -c "import json; print([f['family'] for f in \
  json.load(open('build/web/assets/FontManifest.json'))])"
grep -c Manrope-Regular.ttf build/web/assets/AssetManifest.bin   # 1, so it is in the bundle
```

Changing either is a design-system decision rather than a per-screen one, and it reaches further
than it looks:

| What a font change touches | Why |
|---|---|
| `pubspec.yaml` → `flutter: fonts:` | the family has to be bundled and declared, one entry per weight |
| The **theme**, not a widget | a screen names a family no more than it names a colour; scale overrides belong in `SynapseTypeScale`. The one exception is `markdown_view.dart`'s code span, which asks for `monospace` because that is how the platform is told a run is to be read literally |
| The test harness (`FontLoader`) | declaring it is **necessary but not sufficient**: the test engine has no system fonts, so a bundled family that is not loaded renders every glyph as a filled box. That has already happened here once, and it is why the golden images were once solid rectangles. The harness now reads `FontManifest.json`, so the two cannot drift |
| Every golden | re-recorded, and the diff is the evidence that the change landed. A change that touches no component a golden crops leaves all of them byte-identical — which is itself worth knowing before you go looking for a diff that is not there |
| A licence beside the font | OFL or Apache, committed with the file, the way the skills carry theirs |
| The web bundle | the demo downloads the family, and the numbers this README quotes are measured rather than asserted |

Icons are the same shape of decision with one extra trap: a package whose `IconData` values are not
`const` defeats tree-shaking, so its whole font ships to the browser — Lucide's are `const`, and the
number above is the check. Replacing the Material set means auditing every usage, including the ones
the framework supplies; adding a set for specific glyphs does not.

A fifth trap is the one this change hit: **the framework's own affordances name Material glyphs in
const defaults**, so a scan of `lib/` cannot see them even when every one of the app's own usages has
moved. `flutter build web --release` names them, in the tree-shaker's
`Expected to find fonts for (MaterialIcons, …)` line — which is why that line is quoted above rather
than suppressed.

**Where the files go.** Font and icon files belong in the app bundle — `assets/fonts/` and
`assets/icons/`, with their licences beside them — declared in `pubspec.yaml`. The brief that
decides *which* font or set is a reference under `reference/`, with the files attached to it; the
move into `assets/` happens as part of the work, so nothing is ever in two places.

## Where things are

`lib/` is one directory per layer, and one directory per feature inside the
presentation layer. A feature is found from the directory structure, without a
diagram: there is no `screens/` or `widgets/` directory to search.

| Directory | What lives there |
|---|---|
| `lib/presentation/<feature>/` | One directory per user-facing feature — `notebook/`, `notes/`, `editor/`, `shell/`, `ask/`, `settings/` — each owning its screens, its widgets and its state. A screen belongs to the feature it serves; a target shared by two features gets a directory of its own here rather than a home in `lib/app/` |
| `lib/app/` | Wiring, and nothing that renders: the router, the pure destination resolver, the back handler and the URL strategy. The router names screens and builds none, so no file here defines a widget class, and the token guard asserts it |
| `lib/design/tokens/` | The semantic token tier: colour roles, spacing, radius, type and sizing, each declared for light and dark as a mandatory pair, plus `contrast.dart`, the ratio maths the token tests assert over those pairings, and `glass.dart`, the blur, fill, border and highlight a translucent surface is made of |
| `lib/design/components/` | The shared widgets built from those tokens: answer panel, note card, citation chip, scope control, markdown, inline notice, and the shell's `glass_nav_bar`. A screen consumes tokens and components; it never introduces a literal |
| `lib/domain/` | Entities, and the ports. `NoteRepository`, `EmbeddingProvider`, `LlmProvider`, `SecretStore` and `VectorSearch` live here, with the attachment, image-picker, file-store, library, passage-search, related-notes, notebook-transfer and text-extraction ports. Storage and Flutter are unknown at this layer |
| `lib/data/` | drift schema and queries, FTS5 search, the embedding cache, the repository implementation, the provider adapters, the SSE parser and stemmer, and the conditional import that chooses the text-recognition implementation |
| `lib/core/` | The sealed `Failure` hierarchy and `Result<T>` — the typed error contract |
| `lib/injection.dart` | The composition root, and the only place an implementation is bound to a port. A provider that constructs its own database or embedder breaks the test override |
| `lib/data/sample_notebook.dart` | The curated demo notebook: hand-written so specific retrieval behaviour is demonstrable |
| `lib/presentation/notebook/startup_providers.dart` | Runs startup seeding on the web demo, and refreshes the list once it lands |
| `../packages/synapse_core/` | The pure-Dart half — chunking, retrieval, context, citations, the eval metrics, the indexing planner and export/import serialization. No Flutter import is allowed there |
| `tool/` | Helper scripts: web asset verification, the two browser harnesses (`verify_web_url.mjs` with the SPA fallback, `verify_static_host_fallback.mjs` with the 404 fallback), and `capture_nav_lens.mjs`, which photographs the glass bar's lens and measures it |
| `test/` | The suite: widget and repository tests run against a real in-memory SQLite, the rest are pure functions and goldens |

### What the glass bar's tests can and cannot see

The shell's bar is a `BackdropFilter` behind a translucent fill, with its
destinations and its add button drawn over it. Three claims about it are asserted
without a device. `test/glass_nav_bar_test.dart` drives the real app: each
destination still moves the location, each is announced by name and as selected
or not, only the current one draws a label and it sits beside its icon, the add
button carries a tooltip, no label, a name, focus and a 48dp target, and it opens
a note from all three destinations. The bar's two ends are measured too, because
"at opposite ends with the leftover between them" is a claim about geometry: at
390px the separation is 74.5px of a 360px row, and on a 1024px window it is the
same 74.5px rather than a chasm.
`test/design/glass_tokens_test.dart` holds every blur, fill, border and highlight
value to a written-out inventory and measures the bar's own label against the
fill composited over the worst blurred backdrop the theme can leave — the
scheme's own surfaces and the two ends of their luminance range, 4.75:1 or better
in light mode and 6.89:1 in dark.
`test/glass_bar_golden_test.dart` records the surface in both modes over a
patterned page.

Two things are therefore *unverified* by `flutter test`, and one of them is now
covered in a browser:

1. **What the blur does to a real backdrop, and what it costs.** The host tests
   cannot rasterise a `BackdropFilter`: the golden capture flattens the layer the
   filter samples, so the two bar goldens contain the fill, the hairline, the
   highlight and the layout, and the frosting itself is absent from both. The
   **appearance** half is measured in a browser instead —
   `tool/capture_nav_lens.mjs` drives the built web app in headless Chrome and
   measures the same band of the same page once with the bar over it and once
   with nothing over it: the band under the glass keeps 44% of the edge energy
   and 48% of the ink in light mode, 64% and 69% in dark. The **raster cost** is
   not measured anywhere: the build/pump timings a test harness can produce are
   dominated by harness overhead, so nothing here claims a number for it. What is
   asserted structurally is the region: two filters, each clipped to its own
   rounded element, over the bar's pixels rather than the screen's.
2. **Legibility over real content.** The label's contrast is now measured against
   the blurred backdrop rather than the canvas, and the blur's own bound is
   stated: a blurred backdrop is the *mean* of its neighbourhood, and a mean
   cannot leave the range of the surfaces the theme draws. Over content outside
   that range — a full-bleed white page behind a dark-theme bar, say — no alpha in
   the translucent range keeps a light label at 4.5:1, which is a property of
   translucency rather than of these numbers. The floor asserted is the one the
   app can actually guarantee, over its own palette.

The lens capture is a browser check with a real exit code, not a golden: run it
with `node tool/capture_nav_lens.mjs` after `flutter build web --release`.

### Two non-obvious constraints

1. **A drift column must not be named `text`.** `Table` declares a `text()` column
   builder, so a column called `text` shadows it and drift's generator fails with
   an internal cast error. The chunk text column is called `content` for this
   reason.
2. **The FTS5 table lives in `lib/data/fts.drift`, not in a Dart class.** Drift
   only recognises a virtual table from `CREATE VIRTUAL TABLE` SQL, and
   `build.yaml` must register the `fts5` module or the table is silently dropped
   from the generated schema.

## Text in an image

An image attached to a note is read **on the device**, and the text it holds joins
the note's own text in the search index — so a photographed page is findable by a
word that appears only in it. `TextExtractor` (`lib/domain/text_extraction.dart`)
is the port; `lib/data/text_recognition_platform.dart` chooses the implementation
with a conditional import, so no screen and no domain file knows which one it got:

| Build | Bound recogniser | What it does |
|---|---|---|
| Android, iOS | `OnDeviceTextExtractor` (`lib/data/text_recognition_native.dart`) | the platform's own model, with no key, no network and no account. The bytes are written to a temporary file the engine can open and deleted in a `finally` |
| a host — every `flutter test` run | `SubstituteTextExtractor` (`lib/data/text_recognition.dart`) | reads a payload a test put inside a real, decodable PNG. It is deliberately not an OCR engine and does not pretend to be one |
| the browser | `AbsentTextExtractor` (`lib/data/text_recognition_web.dart`) | reads nothing, reports `isAvailable == false`, and the attachment region says so |

Three consequences are decisions rather than accidents:

- **A refusal is not a failure.** A platform error that refused access to the
  photos or the camera becomes `PhotoPermissionFailure` carrying a sentence that
  names the permission, never a `TextRecognitionFailure`. The bytes were never
  reached, so nothing about the photograph is broken — see
  `deniedAccessMessage` in `lib/data/image_picker.dart`.
- **Deleting an image cancels its recognition.** `DriftNoteRepository` re-reads
  the attachment row after the recogniser answers and discards the result when the
  row is gone, and `removeAttachment` takes the passages with the row. The two
  orders — deleted while reading, deleted after it was indexed — end in the same
  state: nothing the image contributed is findable. What cannot be interrupted is
  the platform call itself; what is cancelled is the job.
- **Reading is visible while it happens.** The region shows `RecognitionProgress`
  (a live region) for as long as the recogniser is running, and removing an image
  is not disabled by a read of another.

### The on-device path is verified by hand

**By hand, not by a test, and no test can cover the engine.**
`test/text_recognition_platform_test.dart` exercises the platform implementation
on a host through the plugin's own method channel: that the attachment's bytes
really reach the platform, that its answer becomes passages whose offsets cut the
text they address, that a failure travels back as a value carrying the
recogniser's id, and that the temporary copy is removed. What that cannot reach is
the engine behind the channel: whether ML Kit recognises a real photograph, and
how well. So the on-device path is **verified by hand** — a real device running
the procedure below is the only verification route — which is the same shape of
limit the hosted answerer has without a key.

To run it, on a real device:

1. `flutter run` on an Android phone or an iPhone.
2. Create a note whose body shares no word with the page, attach a photograph of
   text, and wait for the progress line to go.
3. Search the notes list for a word that appears only in the photograph. It must
   return a passage attributed to that attachment, and tapping it must open the
   attachment at the span the search highlighted.
4. Delete the attachment while the progress line is up (attach a second image and
   remove the first, then the second, to have its control within reach), and
   confirm the word stops being found.
5. **Recorded run.** 2026-10-14, a native Android device, reported by the project
   owner: a note with an attached photographed page is found by a word that appears
   only in the image. That is a person's report and not a command's output, which is
   precisely why the procedure is written down here rather than left to a test — no
   test can reach the engine behind the channel.

### What the browser gets

`text_recognition_platform.dart` resolves to `text_recognition_web.dart` for the
web build, so the recogniser package is not compiled into the browser bundle at
all. That is checked rather than argued, by reading the build's own list of the
libraries dart2js compiled:

```bash
flutter build web --release
DEPS=$(dirname "$(find .dart_tool/flutter_build -name main.dart.js.deps | head -1)")
wc -l < "$DEPS/main.dart.js.deps"        # the libraries dart2js compiled
grep -ci mlkit "$DEPS/main.dart.js.deps" # finds nothing
grep -c  mlkit build/web/main.dart.js    # finds nothing
```

Both greps find nothing in this build, so the recogniser is absent from the web
compile — an observation about this build rather than a claim about tree-shaking.
The control for that observation is to replace the conditional import with
`export 'text_recognition_native.dart';` and rebuild: the greps are then measuring
a build that does carry the recogniser.

## An export has to leave the app

`NotebookFileStore` (`lib/domain/notebook_file_store.dart`) is the port, and
`lib/data/notebook_file_store_platform.dart` chooses the binding with a
conditional import. The port has two reads — the platform's chooser and the app's
own folder — and they are named apart on purpose; the import section below is
about why.

| Build | Bound store | What an export does |
|---|---|---|
| the browser | `PlatformNotebookFileStore` (`lib/data/notebook_file_store_web.dart`) | a blob and an anchor, so the browser downloads the file into the folder the reader's browser uses |
| Android, iOS | `PlatformNotebookFileStore` (`lib/data/notebook_file_store_io.dart`) | writes into the app's own `synapse-exports/` folder, then hands that file to the platform's **share sheet** through `lib/data/notebook_export_handoff.dart`, which is where `share_plus` is imported and nowhere else |
| any other `dart:io` target — none of which this repository builds | the same io store | the same code path; only Android, iOS and macOS reach a real sheet, and there is no `linux/`, `macos/` or `windows/` directory to build one from |
| a platform that is neither | the stub | fails with a sentence rather than pretending |

**Why the share sheet, and not the folder.** Writing into
`${getApplicationDocumentsDirectory()}/synapse-exports/` produces a real file and
a successful return, and on Android that file is invisible: no file manager lists
the sandbox and no other app may open it. Ticket 0027 is that report from a real
device, and the fix is the platform's own mechanism — the app cannot name a
reachable path, and the reader can name one in the sheet.

Three outcomes stay three, and none of them is inferred from another:

- a chosen target is `FileWritten`, and the screen says `Exported 1 note as
  synapse-notebook-<date>.synapse.md` — the file's name, *not* a location the app
  cannot see;
- a dismissed sheet is `FileWriteCancelled`, which the screen does not render at
  all: changing your mind is not an error;
- anything the plugin throws is `FileWriteFailed`, and so is a platform that will
  not share a file at all (Linux and Windows, which is why neither is built here).
  The plugin's exception text is *logged*, not shown — the rule `image_picker.dart`
  already states — and the sentence the reader gets says the export has not left
  Synapse.

**The browser bundle carries the package even though the browser path does not
use it.** `share_plus` declares a web implementation, so `flutter build web`
registers it for that target and compiles it. Nothing on the web export path
reaches it — `notebook_file_store_web.dart` never imports it — and both browser
harnesses pass unchanged. Claiming the web compile is free of it would be a claim
this build contradicts, so it is written down instead.

Check it rather than trusting this paragraph, and **mind which build you read**:
the registrant is generated per build configuration, so a hash left over from
before this dependency existed does not name it. Reading a stale one is how an
earlier correction to this very paragraph got the answer backwards.

```bash
ls -t .dart_tool/flutter_build/*/web_plugin_registrant.dart | head -1 \
  | xargs grep -n 'share_plus'
# prints the import and SharePlusWebPlugin.registerWith(registrar)
```

### What is asserted, and what needs a device

`test/notebook_file_store_io_test.dart` drives the real store against a real
temporary directory with the handoff injected: that the file the system is handed
exists on disk and holds what was exported, that a dismissed sheet comes back
cancelled rather than written or failed, that a handover that failed says so, and
that a write which failed never opens a sheet. `test/notebook_export_handoff_test.dart`
drives the mapping from the plugin's own three-valued status to those three
outcomes, and calls the real handoff once against a host that has no plugin
behind the channel — which is the "nowhere to put it, say so" path, taken for
real rather than through a fake. `test/portable_screen_test.dart` asserts what the
reader is told after each.

**No test shows a share sheet, and none can.** A host has no sheet to show, so
the call that produces those statuses is not exercised anywhere in `flutter test`.
What is therefore *unverified* — and needs a device — is that the sheet appears,
that the reader can choose a destination such as Files or Drive, that the file
arrives there under its exported name, and that dismissing the sheet really comes
back as `dismissed` on that Android version. **No run of that procedure is
recorded here yet.** The procedure, on a real Android device:

1. `flutter run` on the device, open Settings, and press **Export notebook**.
2. The system share sheet must appear. Choose a destination that keeps files —
   Files, or Drive — and save it.
3. Open the destination outside Synapse and confirm the file is there, named
   `synapse-notebook-<date>.synapse.md`, and that its text is the notebook's.
4. Export again and dismiss the sheet. The screen must say nothing: no success
   sentence and no error.
5. Record the run here with its date and the device, as the recogniser's is.

## Importing has to ask for a file

Ticket 0028. Choosing used to read the newest file in the same
`synapse-exports/` folder the export writes into, so the only file this app could
import was one this app had last written, and **a file the reader actually has
could not be imported at all**. The read succeeded, so pressing Import answered
immediately with no chooser and no question — the owner's report, verbatim:

> The picker could not reach my files. It didn't even attempt to open file
> selector. It just shows "1 note is already the same and is left alone"
> immediately I click Import.

The port now names the two capabilities apart, and
`lib/data/notebook_file_store_platform.dart` chooses the binding for the target:

| Build | `readChosen` — what **Choose a file to import** does | `readLastExport` — what the shortcut does |
|---|---|---|
| the browser | the browser's own chooser, built as an `<input type="file">` and clicked (`notebook_file_store_web.dart`). Unchanged by this ticket | fails with a sentence: in a browser an export is a *download*, and a page cannot enumerate the folder the browser chose |
| Android, iOS | the platform's own document picker, through `lib/data/notebook_import_choice.dart` — `Intent.ACTION_OPEN_DOCUMENT` on Android, `UIDocumentPickerViewController` on iOS, so Downloads, a cloud provider and a removable volume are all reachable | reads the newest `*.synapse.md` in `${getApplicationDocumentsDirectory()}/synapse-exports/` |
| a platform that is neither | the stub, failing with a sentence | the same |

**The shortcut stays, and only as a shortcut.** "Import the last thing I
exported" is a legitimate thing to want, and on Android it is the *only* way to
re-read what is already in the app's sandbox — no file manager lists that folder,
so the platform's picker cannot reach it. It is therefore a named control of its
own, **Import the last export instead**, and nothing calls it on the reader's
behalf. Deleting it would have been defensible too; keeping it is what lets the
sandbox copy remain readable without ever being what "choose" silently means.

Three outcomes stay three, and none is inferred from another:

- a file was picked and read is `FileChosen`, and the plan panel names the file —
  `already-mine.synapse.md: 1 note is already the same.` The sentence "already the
  same" is now only sayable about a file that was actually chosen;
- closing the chooser is `FileReadCancelled`, which the screen does not render at
  all, **and which never falls back to reading the app's own folder**. That
  fallback was the defect;
- anything the plugin throws is `FileReadFailed`. The plugin's own exception text
  is *logged*, and the sentence the reader gets says no file could be chosen — the
  rule `image_picker.dart` and the share handoff already state.

**One dependency, and it is `file_selector`.** It was chosen from the
alternatives rather than by default:

- It declares implementations for Android, iOS, the web, macOS, Linux and
  Windows, so no target is left without one. `file_picker` also covers them, but
  it federates Android into a separate package with its own file-copy and
  permission surface, while `file_selector`'s Linux, macOS and Windows packages
  were already in `pubspec.lock` transitively — so this is the smaller addition
  that answers the same question. Measured: `flutter pub get` added exactly four
  entries and changed nothing else.
- `image_picker` cannot be reused: it is a media chooser whose filter is images
  and video, and it cannot name a `.md` file.
- `share_plus` cannot be reused either: it shares *out*. Receiving a share needs
  an Android intent filter and an iOS Share Extension — platform-native
  configuration that would still not answer a button press with a chooser.

**What the web build costs, measured.** `file_selector` declares a web
implementation, so Flutter registers it for the web target and compiles it, even
though the browser path in `notebook_file_store_web.dart` never imports it and
builds its own `<input type="file">`. That is the same shape as `share_plus`
above, and the numbers are the same order:

```bash
ls -t .dart_tool/flutter_build/*/web_plugin_registrant.dart | head -1 \
  | xargs grep -n 'file_selector\|share_plus'
# prints: import 'package:file_selector_web/file_selector_web.dart';
#         FileSelectorWeb.registerWith(registrar);
#         import 'package:share_plus/src/share_plus_web.dart';
#         SharePlusWebPlugin.registerWith(registrar);

DEPS=$(dirname "$(find .dart_tool/flutter_build -name main.dart.js.deps | head -1)")
grep -ci file_selector "$DEPS/main.dart.js.deps"   # 10 libraries, of 2494
grep -ci share_plus     "$DEPS/main.dart.js.deps"  #  4 libraries
grep -c  file_selector  build/web/main.dart.js     # 0, as for share_plus
grep -ci file_selector  build/web/assets/NOTICES   # 7 attributed packages
```

The last two are the honest half: `main.dart.js` names neither package — dart2js
minifies the identifiers away, which is why a zero there is *not* evidence that
the code is absent — while `NOTICES` attributes both, so both really are in this
build. What the browser *uses* is the `<input type="file">` in
`notebook_file_store_web.dart`, which imports neither package. Both browser
harnesses pass unchanged: 12/12 browser checks and 13/13 static-host checks from
`tool/verify_web.sh`, which is part of the gate and is what settles it rather than
this paragraph.

### What is asserted, and what needs a device

`test/notebook_file_store_io_test.dart` drives the real store against a real
temporary directory with the chooser injected: that `readChosen` asks the seam and
reads what it answers, that cancelling it is `FileReadCancelled` and **does not**
read an export that is sitting in the app's own folder, that a chooser which
broke is a failure with a sentence, and that the shortcut still reads the newest
`*.synapse.md`. One test there calls `pickWithSystemChooser` for real against a
host that has no plugin behind the channel — the "nowhere to ask, say so" path,
taken rather than faked. `test/notebook_transfer_test.dart` proves the two reads
cannot stand in for one another: cancelling the chooser imports nothing even with
a matching export waiting, and the shortcut reads the folder only when it is
asked for by name. `test/portable_screen_test.dart` asserts what the reader is
told after each, including that a cancelled chooser produces **no** "already the
same" sentence.

**No test opens a real file chooser, and none can.** A host has no chooser to
show, so what is *unverified* — and needs a device — is that the picker appears
when Import is pressed, that a file chosen from outside the app (Downloads, Drive,
a cloud provider) arrives with its text, and that dismissing the picker really
reports a cancellation on that Android version. Only the first of those is new;
the export half of this procedure is ticket 0027's and is recorded above.
**No run of this procedure is recorded here yet.** The procedure, on a real
Android device:

1. Get a file the app did not write onto the device: mail the export to yourself,
   or copy `synapse-notebook-<date>.synapse.md` into Downloads or Drive.
2. `flutter run` on the device, open Settings, and press **Choose a file to
   import**. The system document picker must appear — *not* an immediate answer
   and not a spinner.
3. Pick the file from step 1. Its name must appear in the sentence above the
   controls, and the notes it holds must arrive: new ones as "would be added", the
   ones that differ as ticked decisions.
4. Press **Choose a file to import** again and dismiss the picker. The screen must
   say nothing at all — no success sentence, no error, and above all no "already
   the same".
5. Press **Import the last export instead** and confirm it reads the app's own
   folder, naming the file it read, without opening any picker.
6. Record the run here with its date and the device, as the recogniser's is.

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

`useShareableUrls()` in `lib/app/url_strategy.dart` selects the path strategy, and
`main` reads the browser's own URL through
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
missing its `index.html` says so once instead of redirecting forever. In the
gate's run both harnesses were pointed at the root mount, which the static-host
harness reported as thirteen checks and the rewriting-server harness as twelve.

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
public.
