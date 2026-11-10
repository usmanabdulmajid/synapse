library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/app/destinations.dart';
import 'package:synapse_app/app/url_strategy.dart';
import 'package:synapse_app/l10n/l10n.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));

  group('the tab title names the app and the destination', () {
    test('every destination has a name in the reader\'s language', () {
      expect(destinationTitle(en, const NotesListDestination()), 'Notes');
      expect(destinationTitle(en, const NewNoteDestination()), 'New note');
      expect(destinationTitle(en, const NoteDestination(id: 'house')), 'Note');
      expect(
        destinationTitle(en, const RelatedNotesDestination(noteId: 'house')),
        'Related notes',
      );
      expect(destinationTitle(en, const AskDestination()), 'Ask');
      expect(
        destinationTitle(en, const OtherRetrievedNotesDestination()),
        'Other Retrieved Notes',
      );
      expect(destinationTitle(en, const SettingsDestination()), 'Settings');
      expect(destinationTitle(en, const HowItWorksDestination()), isNotEmpty);
      expect(destinationTitle(en, const LanguageDestination()), 'Language');
    });

    test('every destination name is translated', () {
      for (final locale in AppLocalizations.supportedLocales) {
        final l10n = lookupAppLocalizations(locale);
        for (final destination in const [
          NotesListDestination(),
          NoteDestination(id: 'house'),
          RelatedNotesDestination(noteId: 'house'),
          NewNoteDestination(),
          AskDestination(),
          OtherRetrievedNotesDestination(),
          SettingsDestination(),
          AnswerGenerationDestination(),
          SearchIndexingDestination(),
          NotebookDataDestination(),
          PrivacyStorageDestination(),
          HowItWorksDestination(),
          AdvancedDemoDestination(),
          LanguageDestination(),
        ]) {
          expect(
            destinationTitle(l10n, destination),
            isNotEmpty,
            reason: '${locale.languageCode} ${destination.runtimeType}',
          );
        }
      }
    });

    test('the browser tab title names the app as well as the screen', () {
      expect(
        pageTitleFor(destinationTitle(en, const NotesListDestination())),
        'Notes · Synapse',
      );
      expect(
        pageTitleFor(destinationTitle(en, const AskDestination())),
        'Ask · Synapse',
      );
      expect(
        pageTitleFor(
          destinationTitle(en, const OtherRetrievedNotesDestination()),
        ),
        'Other Retrieved Notes · Synapse',
      );
      expect(
        pageTitleFor(destinationTitle(en, const SettingsDestination())),
        'Settings · Synapse',
      );
      expect(
        pageTitleFor(destinationTitle(en, const NoteDestination(id: 'house'))),
        'Note · Synapse',
      );

      expect(
        pageTitleFor(
          destinationTitle(en, const RelatedNotesDestination(noteId: 'house')),
        ),
        'Related notes · Synapse',
      );
    });

    test('the notes list is the title a cold load of the root shows', () {
      expect(
        pageTitleFor(destinationTitle(en, const RouteResolver().resolve('/'))),
        'Notes · Synapse',
      );
    });
  });

  group('the app name is one string in one place', () {
    test('the title is composed from the shared app name', () {
      expect(appName, 'Synapse');
      expect(pageTitleSuffix, ' · $appName');
    });
  });

  group('a cold load opens the location in the address bar', () {
    test('a path URL is used exactly as the browser reports it', () {
      expect(initialLocationFor(Uri.parse('https://example.test/ask')), '/ask');
      expect(
        initialLocationFor(Uri.parse('https://example.test/notes/house')),
        '/notes/house',
      );
    });

    test('a query string is kept, so a highlighted span survives', () {
      expect(
        initialLocationFor(
          Uri.parse('https://example.test/notes/house?start=10&end=20'),
        ),
        '/notes/house?start=10&end=20',
      );
    });

    test('the site root opens the default destination', () {
      expect(initialLocationFor(Uri.parse('https://example.test/')), '/notes');
      expect(initialLocationFor(Uri.parse('http://localhost:8080/')), '/notes');
    });

    test(
      'a base href is stripped, so the app is not opened on its own host',
      () {
        expect(
          initialLocationFor(
            Uri.parse('https://example.test/synapse/notes/house'),
            basePath: '/synapse',
          ),
          '/notes/house',
        );
      },
    );

    test('a location the app does not know still opens the app', () {
      expect(
        initialLocationFor(Uri.parse('https://example.test/not-a-screen')),
        '/not-a-screen',
      );
    });
  });
}
