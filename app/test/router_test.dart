library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/app/destinations.dart';

void main() {
  const resolver = RouteResolver();

  group('resolution', () {
    test('the notes list is addressable', () {
      expect(resolver.resolve('/notes'), const NotesListDestination());
    });

    test('a single note carries its id', () {
      expect(
        resolver.resolve('/notes/house'),
        const NoteDestination(id: 'house'),
      );
    });

    test('a note\'s related notes carry the note\'s id', () {
      expect(
        resolver.resolve('/notes/house/related'),
        const RelatedNotesDestination(noteId: 'house'),
      );
    });

    test('the related segment changes no existing location', () {
      expect(resolver.resolve('/notes'), const NotesListDestination());
      expect(resolver.resolve('/notes/new'), const NewNoteDestination());
      expect(
        resolver.resolve('/notes/house'),
        const NoteDestination(id: 'house'),
      );
      expect(resolver.resolve('/ask'), const AskDestination());
      expect(
        resolver.resolve('/ask/other'),
        const OtherRetrievedNotesDestination(),
      );
      expect(resolver.resolve('/settings'), const SettingsDestination());

      expect(resolver.resolve('/notes/house/extra'), defaultDestination);
    });

    test('ask is addressable', () {
      expect(resolver.resolve('/ask'), const AskDestination());
      expect(
        resolver.resolve('/ask/other'),
        const OtherRetrievedNotesDestination(),
      );
    });

    test('settings is addressable', () {
      expect(resolver.resolve('/settings'), const SettingsDestination());
    });

    test('each settings page has an address under settings', () {
      expect(
        resolver.resolve('/settings/answer'),
        const AnswerGenerationDestination(),
      );
      expect(
        resolver.resolve('/settings/indexing'),
        const SearchIndexingDestination(),
      );
      expect(
        resolver.resolve('/settings/data'),
        const NotebookDataDestination(),
      );
      expect(
        resolver.resolve('/settings/privacy'),
        const PrivacyStorageDestination(),
      );
      expect(
        resolver.resolve('/settings/advanced'),
        const AdvancedDemoDestination(),
      );

      expect(resolver.resolve('/settings/unknown'), defaultDestination);
    });

    test('the root location resolves to the default destination', () {
      expect(resolver.resolve('/'), defaultDestination);
    });

    test(
      'an unknown location resolves to the default rather than throwing',
      () {
        expect(resolver.resolve('/does-not-exist'), defaultDestination);
        expect(resolver.resolve(''), defaultDestination);
        expect(resolver.resolve('/notes/house/extra'), defaultDestination);
      },
    );

    test('a trailing slash does not change the destination', () {
      expect(resolver.resolve('/settings/'), const SettingsDestination());
    });

    test('a query string is ignored', () {
      expect(resolver.resolve('/ask?q=key'), const AskDestination());
    });

    test('an encoded note id is decoded', () {
      expect(
        resolver.resolve('/notes/a%20b'),
        const NoteDestination(id: 'a b'),
      );
    });
  });

  group('addressability', () {
    test('every destination knows its own location', () {
      expect(const NotesListDestination().location, '/notes');
      expect(const NoteDestination(id: 'house').location, '/notes/house');
      expect(
        const RelatedNotesDestination(noteId: 'house').location,
        '/notes/house/related',
      );
      expect(const AskDestination().location, '/ask');
      expect(const OtherRetrievedNotesDestination().location, '/ask/other');
      expect(const SettingsDestination().location, '/settings');
      expect(const AnswerGenerationDestination().location, '/settings/answer');
      expect(const SearchIndexingDestination().location, '/settings/indexing');
      expect(const NotebookDataDestination().location, '/settings/data');
      expect(const PrivacyStorageDestination().location, '/settings/privacy');
      expect(const AdvancedDemoDestination().location, '/settings/advanced');
    });

    test('a note id needing an escape is encoded in its location', () {
      expect(const NoteDestination(id: 'a b').location, '/notes/a%20b');
    });

    test('the related address encodes the id in the same position', () {
      expect(
        const RelatedNotesDestination(noteId: 'a b').location,
        '/notes/a%20b/related',
      );
      expect(
        resolver.resolve('/notes/a%20b/related'),
        const RelatedNotesDestination(noteId: 'a b'),
      );
    });

    test('a resolved location round-trips to the same destination', () {
      const destinations = [
        NotesListDestination(),
        NoteDestination(id: 'house'),
        RelatedNotesDestination(noteId: 'house'),
        RelatedNotesDestination(noteId: 'a b'),
        AskDestination(),
        OtherRetrievedNotesDestination(),
        SettingsDestination(),
        AnswerGenerationDestination(),
        SearchIndexingDestination(),
        NotebookDataDestination(),
        PrivacyStorageDestination(),
        AdvancedDemoDestination(),
      ];
      for (final destination in destinations) {
        expect(resolver.resolve(destination.location), destination);
      }
    });
  });

  group('known locations', () {
    test('the resolver knows what it can address', () {
      expect(resolver.isKnown('/notes/house'), isTrue);

      expect(resolver.isKnown('/notes/house/related'), isTrue);
      expect(resolver.isKnown('/ask/other'), isTrue);
      expect(resolver.isKnown('/settings/answer'), isTrue);
      expect(resolver.isKnown('/settings/unknown'), isFalse);
      expect(resolver.isKnown('/does-not-exist'), isFalse);
    });

    test('the default destination is the notes list', () {
      expect(defaultDestination, const NotesListDestination());
      expect(defaultLocation, '/notes');
    });
  });

  group('what back means', () {
    test('a route above the current one is popped, wherever that is', () {
      for (final location in ['/notes', '/notes/house', '/ask', '/settings']) {
        expect(
          resolver.back(location, canPop: true),
          const PopBack(),
          reason: 'at $location',
        );
      }
    });

    test('a note that is not a pushed route goes to the notes list', () {
      expect(
        resolver.back('/notes/house', canPop: false),
        const GoBack(NotesListDestination()),
      );
    });

    test('a non-default destination goes to the notes list', () {
      expect(
        resolver.back('/ask', canPop: false),
        const GoBack(NotesListDestination()),
      );
      expect(
        resolver.back('/settings', canPop: false),
        const GoBack(NotesListDestination()),
      );
    });

    test('the other retrieved notes go back to the answer, not the list', () {
      expect(
        resolver.back('/ask/other', canPop: false),
        const GoBack(AskDestination()),
      );
    });

    test('the related notes go back to the note they are about', () {
      expect(
        resolver.back('/notes/house/related', canPop: false),
        const GoBack(NoteDestination(id: 'house')),
      );

      expect(
        resolver.back('/notes/a%20b/related', canPop: false),
        const GoBack(NoteDestination(id: 'a b')),
      );
    });

    test('a settings page goes back to the settings overview', () {
      for (final location in [
        '/settings/answer',
        '/settings/indexing',
        '/settings/data',
        '/settings/privacy',
        '/settings/advanced',
      ]) {
        expect(
          resolver.back(location, canPop: false),
          const GoBack(SettingsDestination()),
          reason: 'at $location',
        );
      }
    });

    test('only the default destination leaves the app', () {
      expect(resolver.back('/notes', canPop: false), const LeaveApp());
    });

    test('an unknown location is the default, so back leaves from there', () {
      expect(resolver.back('/does-not-exist', canPop: false), const LeaveApp());
    });
  });
}
