<div align="center">

# Synapse

A local-first notebook that searches your notes and answers questions from them.

[![License: MIT](https://img.shields.io/badge/license-MIT-blue?style=flat-square)](LICENSE)

</div>

Synapse is a Flutter app for writing and finding notes. It runs on Android, iOS, and the web. You can search with the words you remember. You can also ask a question in your own words and open the passage behind a cited answer. Synapse has no account. An API key (a private code for an online service) is optional.

## What you can do

- Write, edit, and delete notes with Markdown formatting, tags, checklists, images, and a page color.
- Search passages by the words in them.
- Ask a question and open the source passage behind a cited answer.
- Follow related notes from the note you are reading.
- Find text in an attached image on Android and iOS, then search for that text.
- Export or import the notebook. An import shows conflicts before it changes a note.

![An answer in Synapse, with a numbered citation and the note passage it opens](docs/answer-cited.png)

## How it works

Synapse breaks each note into passages at sentence and paragraph breaks. A passage is a short section of a note. Each passage keeps its exact position in the note, so a search result or citation can open the right text.

Search uses two rankings. The first looks for the words in your question. The second builds a vector (a list of numbers based on their words) for the question and for each passage. It compares those vectors. The default vector uses word overlap, not a model that understands meaning. Synapse combines the two ordered lists by position, so a strong result in either list can move up.

To answer a question, Synapse runs that search and gives the best passages to an answerer. Each passage gets a number, such as `[1]`. Without a key, the answerer quotes a matching sentence from one of those passages. With a key, a language model writes an answer from the passages it receives. A language model is a program that writes text from an input.

After the answer arrives, Synapse compares each source number with the passages it supplied. An answer that cites a number it was not given is marked ungrounded. An answer with no citation is marked uncited, unless it says the notes do not answer the question. A citation opens its source passage. This comparison shows where an answer points, but it does not prove that the passage supports every claim.

## Your data

Your notebook lives on your device. On the web, it lives in browser storage. With no key, search and answers run locally, and Synapse sends no notes to a server. On Android and iOS, text recognition for images also runs locally.

The built-in hosted provider is Groq. When you add a Groq key in Settings, Synapse sends the question and the selected passages to Groq. Groq writes the answer. The rest of the notebook stays on your device. On the web build, the key is stored in browser storage. Remove that key in Settings to return to local answers.

## Run it

Synapse has no published app package or hosted demo yet. You can run it from source.

You need Flutter with Dart 3.13.2 or newer and a working target: Android, iOS, or Chrome. Run `flutter doctor` to find missing tools. Install them before you continue.

```bash
git clone https://github.com/usmanabdulmajid/synapse.git
cd synapse/app
flutter pub get
flutter run
```

Flutter asks you to choose a target when more than one is connected. For a browser build, prepare the browser database files and start Chrome:

```bash
./tool/fetch_web_assets.sh
flutter run -d chrome
```

On an empty notebook, the web build loads sample notes so you can try search and answers.

To use the optional model, open Settings, then Answer generation. Add a Groq API key. Without a key, Synapse uses the local answerer.

## Limits

- The default search compares shared words. A note that uses different words can be missed. The optional model writes from the passages that this search found, so it does not remove this limit.
- The local answerer selects one matching sentence by word overlap. It can miss the best sentence.
- A citation points to a supplied passage. It does not prove that the passage supports the claim. A model can still make mistakes.
- The web build does not read text from images. Notebook export leaves out image files and reports how many it omits.

## Project layout

- `app/` contains the Flutter app for Android, iOS, and the web.
- `packages/synapse_core/` holds the plain Dart code for splitting notes, ranking passages, preparing the text for the answerer, and matching citations to supplied passages. It contains no screen code.

## Contributing

Issues and pull requests are welcome. Open an issue before a large change so the scope can be discussed. The [app guide](app/README.md) covers the development workflow and test commands.

## License

MIT. See [LICENSE](LICENSE).
