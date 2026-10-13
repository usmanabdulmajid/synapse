library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/presentation/destinations.dart';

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

    test('ask is addressable', () {
      expect(resolver.resolve('/ask'), const AskDestination());
    });

    test('settings is addressable', () {
      expect(resolver.resolve('/settings'), const SettingsDestination());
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
      expect(const AskDestination().location, '/ask');
      expect(const SettingsDestination().location, '/settings');
    });

    test('a note id needing an escape is encoded in its location', () {
      expect(const NoteDestination(id: 'a b').location, '/notes/a%20b');
    });

    test('a resolved location round-trips to the same destination', () {
      const destinations = [
        NotesListDestination(),
        NoteDestination(id: 'house'),
        AskDestination(),
        SettingsDestination(),
      ];
      for (final destination in destinations) {
        expect(resolver.resolve(destination.location), destination);
      }
    });
  });

  group('known locations', () {
    test('the resolver knows what it can address', () {
      expect(resolver.isKnown('/notes/house'), isTrue);
      expect(resolver.isKnown('/does-not-exist'), isFalse);
    });

    test('the default destination is the notes list', () {
      expect(defaultDestination, const NotesListDestination());
      expect(defaultLocation, '/notes');
    });
  });
}
