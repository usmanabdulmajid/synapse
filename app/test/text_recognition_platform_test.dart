library;

import 'dart:io';
import 'dart:math' show Point;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:synapse_app/core/failure.dart';
import 'package:synapse_app/data/text_recognition_mapping.dart';
import 'package:synapse_app/data/text_recognition_native.dart';

import 'support/image_bytes.dart';

const MethodChannel mlkitChannel = MethodChannel(
  'google_mlkit_text_recognizer',
);

TextBlock block(String text) => TextBlock(
  text: text,
  lines: const <TextLine>[],
  boundingBox: Rect.zero,
  recognizedLanguages: const <String>[],
  cornerPoints: const <Point<int>>[],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<MethodCall> calls;
  late Uint8List handedOver;
  late String handedOverPath;

  void mockEngine({
    required String text,
    Object? Function(MethodCall call)? fail,
  }) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(mlkitChannel, (call) async {
          calls.add(call);
          if (call.method == 'vision#closeTextRecognizer') return null;
          if (call.method != 'vision#startTextRecognizer') return null;
          final failure = fail?.call(call);
          if (failure != null) throw failure;
          final arguments = call.arguments as Map<Object?, Object?>;
          final image = arguments['imageData'] as Map<Object?, Object?>;
          handedOverPath = image['path']! as String;

          handedOver = File(handedOverPath).readAsBytesSync();
          return <Object?, Object?>{'text': text, 'blocks': <Object?>[]};
        });
  }

  setUp(() {
    calls = <MethodCall>[];
    handedOver = Uint8List(0);
    handedOverPath = '';
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(mlkitChannel, null);
  });

  group('the engine\'s answer becomes passages with usable offsets', () {
    test('a located block carries the span it occupies in the page', () {
      const page =
          'Service log, page four.\n\nThe pressure was set to 1.2 bar.';
      final imageText = imageTextFromRecognised(
        text: page,
        blocks: [
          block('Service log, page four.'),
          block('The pressure was set to 1.2 bar.'),
        ],
      );

      expect(imageText.passages, hasLength(2));
      for (final passage in imageText.passages) {
        expect(
          page.substring(passage.start, passage.end),
          passage.text,
          reason:
              'the port\'s invariant: cutting the page with the offsets yields '
              'the passage, which is what a citation opens',
        );
      }
      expect(
        imageText.passages.last.start,
        greaterThan(0),
        reason:
            'the second block sits after the first, so an implementation that '
            'wrote 0..length for everything would be caught here',
      );
    });

    test('a block that cannot be located is dropped, and the rest kept', () {
      const page = 'First paragraph.\n\nSecond paragraph.';
      final imageText = imageTextFromRecognised(
        text: page,
        blocks: [
          block('First paragraph.'),
          block('A block that is not there.'),
        ],
      );

      expect(imageText.passages, hasLength(1));
      expect(imageText.passages.single.text, 'First paragraph.');
    });

    test('no locatable block still indexes the page by paragraph', () {
      const page = 'One.\n\nTwo.';
      final imageText = imageTextFromRecognised(
        text: page,
        blocks: [block('nothing like this appears in the page')],
      );

      expect(imageText.passages, hasLength(2));
      expect(
        imageText.passages.map((passage) => passage.text),
        containsAll(<String>['One.', 'Two.']),
      );
    });

    test('a page with no visible character is a success with no passages', () {
      final imageText = imageTextFromRecognised(text: '   \n ', blocks: []);
      expect(imageText.passages, isEmpty);
      expect(imageText.isEmpty, isTrue);
    });
  });

  group('the extractor, over the plugin\'s own channel', () {
    test('the bytes reach the platform and its answer becomes passages', () async {
      const page = 'Boiler room, Tuesday.';
      mockEngine(text: page);
      final bytes = pngWithText(page);

      final result = await const OnDeviceTextExtractor().extract(bytes);

      expect(result.isOk, isTrue);
      expect(result.valueOrNull!.text, page);
      expect(
        handedOver,
        bytes,
        reason:
            'the engine was handed the attachment\'s own bytes, written where '
            'it could read them',
      );

      final request = calls.first.arguments as Map<Object?, Object?>;
      expect(
        request['script'],
        TextRecognitionScript.latin.index,
        reason:
            'the Latin model, which is the one the platform binding asks for',
      );
      expect((request['imageData']! as Map<Object?, Object?>)['type'], 'file');
      expect(
        File(handedOverPath).existsSync(),
        isFalse,
        reason:
            'the temporary copy is removed: a photograph left in the system '
            'scratch directory is someone\'s page outliving the read',
      );
      expect(calls.last.method, 'vision#closeTextRecognizer');
    });

    test(
      'bytes that are not an image are still offered, with a plain suffix',
      () async {
        mockEngine(text: 'anything');
        final result = await const OnDeviceTextExtractor().extract(
          notAnImage(),
        );

        expect(result.isOk, isTrue);
        expect(handedOverPath, endsWith('.img'));
      },
    );

    test('a platform failure is a value naming the recogniser', () async {
      mockEngine(
        text: '',
        fail: (_) => PlatformException(code: 'vision#failure', message: 'no'),
      );

      final result = await const OnDeviceTextExtractor().extract(tinyPng());

      expect(result.isErr, isTrue);
      final failure = result.failureOrNull;
      expect(failure, isA<TextRecognitionFailure>());
      expect(
        (failure! as TextRecognitionFailure).recogniserId,
        'mlkit-on-device-latin',
        reason: 'a failure says which recogniser failed',
      );
      expect((failure as TextRecognitionFailure).detail, isNotEmpty);
    });

    test('the recogniser names the script it reads', () {
      expect(
        const OnDeviceTextExtractor().recogniserId,
        'mlkit-on-device-latin',
      );
      expect(
        const OnDeviceTextExtractor(script: TextRecognitionScript.japanese)
            .recogniserId,
        'mlkit-on-device-japanese',
        reason: 'two scripts are two readers of the same image, so they are two ids',
      );
      expect(const OnDeviceTextExtractor().isAvailable, isTrue);
    });
  });
}
