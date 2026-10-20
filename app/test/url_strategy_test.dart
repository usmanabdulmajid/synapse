library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/app/destinations.dart';
import 'package:synapse_app/app/url_strategy.dart';

void main() {
  group('the tab title names the app and the destination', () {
    test('every destination has a display name, including the default', () {
      expect(const NotesListDestination().displayTitle, 'Notes');
      expect(const NewNoteDestination().displayTitle, 'New note');
      expect(const NoteDestination(id: 'house').displayTitle, 'Note');
      expect(
        const RelatedNotesDestination(noteId: 'house').displayTitle,
        'Related notes',
      );
      expect(const AskDestination().displayTitle, 'Ask');
      expect(
        const OtherRetrievedNotesDestination().displayTitle,
        'Other Retrieved Notes',
      );
      expect(const SettingsDestination().displayTitle, 'Settings');
    });

    test('the browser tab title names the app as well as the screen', () {
      expect(pageTitleFor(const NotesListDestination()), 'Notes · Synapse');
      expect(pageTitleFor(const AskDestination()), 'Ask · Synapse');
      expect(
        pageTitleFor(const OtherRetrievedNotesDestination()),
        'Other Retrieved Notes · Synapse',
      );
      expect(pageTitleFor(const SettingsDestination()), 'Settings · Synapse');
      expect(
        pageTitleFor(const NoteDestination(id: 'house')),
        'Note · Synapse',
      );

      expect(
        pageTitleFor(const RelatedNotesDestination(noteId: 'house')),
        'Related notes · Synapse',
      );
    });

    test('the notes list is the title a cold load of the root shows', () {
      expect(
        pageTitleFor(const RouteResolver().resolve('/')),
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
