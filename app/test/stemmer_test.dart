library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/stemmer.dart';

void main() {
  group('stems that must agree', () {
    const pairs = <List<String>>[
      ['agree', 'agreed'],
      ['agree', 'agrees'],
      ['launch', 'launched'],
      ['launch', 'launching'],
      ['send', 'sending'],
      ['keep', 'keeping'],
      ['tier', 'tiers'],
      ['plan', 'plans'],
      ['dollar', 'dollars'],
      ['know', 'knows'],
      ['meeting', 'meetings'],
      ['note', 'notes'],
      ['price', 'pricing'],
    ];

    for (final pair in pairs) {
      test('"${pair[0]}" and "${pair[1]}"', () {
        expect(stemOf(pair[0]), stemOf(pair[1]));
      });
    }
  });

  group('stems that must NOT agree', () {
    const pairs = <List<String>>[
      ['send', 'sentence'],
      ['price', 'prince'],
      ['tier', 'tiger'],
      ['class', 'clas'],
      ['meeting', 'met'],
      ['plan', 'planet'],
    ];

    for (final pair in pairs) {
      test('"${pair[0]}" and "${pair[1]}"', () {
        expect(stemOf(pair[0]), isNot(stemOf(pair[1])));
      });
    }
  });

  group('properties', () {
    test('is stable — stemming a stem changes nothing', () {
      for (final word in [
        'launch',
        'sending',
        'tiers',
        'pricing',
        'meetings',
      ]) {
        final once = stemOf(word);
        expect(stemOf(once), once, reason: 'stemming "$word" twice differed');
      }
    });

    test('leaves a short word alone', () {
      for (final word in ['a', 'is', 'the', 'two']) {
        expect(stemOf(word), word);
      }
    });

    test('is case-sensitive, because callers lowercase first', () {
      expect(stemOf('Plans'), isNot(stemOf('plans')));
    });
  });

  group('accepted collisions', () {
    test('"note" and "not" land on the same stem, which is harmless', () {
      expect(stemOf('note'), stemOf('not'));
    });
  });
}
