library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/content_hash.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/data/vector_codec.dart';

void main() {
  group('vector codec', () {
    test('round-trips a vector exactly', () {
      final original = Float32List.fromList([0.5, -0.25, 1.0, 0.0, -1.0]);

      final decoded = decodeVector(encodeVector(original));

      expect(decoded, isNotNull);
      expect(decoded, equals(original));
    });

    test('round-trips a single component', () {
      final original = Float32List.fromList([0.125]);
      expect(decodeVector(encodeVector(original)), original);
    });

    test('encodes four bytes per component', () {
      expect(encodeVector(Float32List(10)), hasLength(40));
    });

    test('rejects a blob whose length is not a whole number of floats', () {
      expect(decodeVector(Uint8List.fromList([1, 2, 3])), isNull);
      expect(decodeVector(Uint8List(0)), isNull);
    });

    test(
      'decoding does not depend on the source buffer being exactly sized',
      () {
        final backing = Uint8List(64);
        final encoded = encodeVector(Float32List.fromList([1.0, 2.0]));
        backing.setRange(8, 8 + encoded.length, encoded);
        final view = Uint8List.sublistView(backing, 8, 8 + encoded.length);

        final decoded = decodeVector(view);

        expect(decoded, isNotNull);
        expect(decoded, hasLength(2));
        expect(decoded![0], 1.0);
        expect(decoded[1], 2.0);
      },
    );
  });

  group('content hashing', () {
    test('is stable for identical text', () {
      expect(contentHash('same text'), contentHash('same text'));
    });

    test('differs for different text', () {
      expect(contentHash('a'), isNot(contentHash('b')));
    });

    test('is sensitive to whitespace, because offsets depend on it', () {
      expect(contentHash('two words'), isNot(contentHash('two  words')));
    });

    test('the cache key is a prefix of the content hash', () {
      const text = 'some chunk text';
      expect(contentHash(text).startsWith(cacheKey(text)), isTrue);
      expect(cacheKey(text), hasLength(32));
    });
  });

  group('LocalHashEmbeddingProvider', () {
    test(
      'is deterministic, which is what makes the index safe to rebuild',
      () async {
        final provider = LocalHashEmbeddingProvider();

        final first = (await provider.embedOne('the kettle boils'))
            .valueOrNull!;
        final second = (await provider.embedOne('the kettle boils'))
            .valueOrNull!;

        expect(first, equals(second));
      },
    );

    test('emits the declared width', () async {
      final provider = LocalHashEmbeddingProvider(dimensions: 128);
      final vector = (await provider.embedOne('anything')).valueOrNull!;

      expect(provider.dimensions, 128);
      expect(vector, hasLength(128));
    });

    test('L2-normalises its output', () async {
      final provider = LocalHashEmbeddingProvider(dimensions: 256);
      final vector = (await provider.embedOne('alpha beta gamma delta'))
          .valueOrNull!;

      var sumSquares = 0.0;
      for (final value in vector) {
        sumSquares += value * value;
      }

      expect(sumSquares, closeTo(1.0, 1e-5));
    });

    test('scores overlapping text above unrelated text', () async {
      final provider = LocalHashEmbeddingProvider(dimensions: 512);
      final note = (await provider.embedOne(
        'the espresso machine needs descaler',
      )).valueOrNull!;
      final related = (await provider.embedOne('espresso machine descaler'))
          .valueOrNull!;
      final unrelated = (await provider.embedOne(
        'tomatoes need watering in summer',
      )).valueOrNull!;

      var relatedScore = 0.0;
      var unrelatedScore = 0.0;
      for (var i = 0; i < note.length; i++) {
        relatedScore += note[i] * related[i];
        unrelatedScore += note[i] * unrelated[i];
      }

      expect(relatedScore, greaterThan(unrelatedScore));
      expect(relatedScore, greaterThan(0.5));
    });

    test('an empty document yields a zero vector, not NaN', () async {
      final provider = LocalHashEmbeddingProvider(dimensions: 64);
      final vector = (await provider.embedOne('   ')).valueOrNull!;

      expect(vector.every((v) => v == 0), isTrue);
    });

    test('a batch preserves order and length', () async {
      final provider = LocalHashEmbeddingProvider(dimensions: 64);
      final result = await provider.embed(['one', 'two', 'three']);
      final vectors = result.valueOrNull!;

      expect(vectors, hasLength(3));
      expect(vectors[0], equals((await provider.embedOne('one')).valueOrNull));
      expect(
        vectors[2],
        equals((await provider.embedOne('three')).valueOrNull),
      );
    });

    test('carries a provider id that encodes the width', () {
      expect(
        LocalHashEmbeddingProvider(dimensions: 256).providerId,
        isNot(LocalHashEmbeddingProvider(dimensions: 512).providerId),
      );
    });
  });
}
