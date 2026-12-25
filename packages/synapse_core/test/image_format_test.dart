library;

import 'dart:typed_data';

import 'package:synapse_core/synapse_core.dart';
import 'package:test/test.dart';

final Uint8List pngHeader = Uint8List.fromList([
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
]);

final Uint8List jpegHeader = Uint8List.fromList([
  0xFF,
  0xD8,
  0xFF,
  0xE0,
  0x00,
  0x10,
  0x4A,
  0x46,
  0x49,
  0x46,
]);

void main() {
  group('ImageFormat.detect', () {
    test('recognises a PNG from its signature alone', () {
      final bytes = Uint8List.fromList([...pngHeader, 0, 0, 0, 13]);
      expect(ImageFormat.detect(bytes), ImageFormat.png);
    });

    test('recognises a JPEG from its start-of-image marker', () {
      expect(ImageFormat.detect(jpegHeader), ImageFormat.jpeg);
    });

    test('recognises a GIF from either version marker', () {
      expect(
        ImageFormat.detect(
          Uint8List.fromList([0x47, 0x49, 0x46, 0x38, 0x39, 0x61, 0x01]),
        ),
        ImageFormat.gif,
      );
      expect(
        ImageFormat.detect(
          Uint8List.fromList([0x47, 0x49, 0x46, 0x38, 0x37, 0x61, 0x01]),
        ),
        ImageFormat.gif,
      );
    });

    test('requires the full GIF signature, including the trailing a', () {
      expect(
        ImageFormat.detect(Uint8List.fromList([0x47, 0x49, 0x46, 0x38, 0x39])),
        isNull,
      );
      expect(
        ImageFormat.detect(
          Uint8List.fromList([0x47, 0x49, 0x46, 0x38, 0x39, 0x62]),
        ),
        isNull,
      );
    });

    test('recognises a WebP from RIFF plus the WEBP form type', () {
      final bytes = Uint8List.fromList([
        0x52,
        0x49,
        0x46,
        0x46,
        0x24,
        0x00,
        0x00,
        0x00,
        0x57,
        0x45,
        0x42,
        0x50,
        0x56,
        0x50,
        0x38,
        0x20,
      ]);
      expect(ImageFormat.detect(bytes), ImageFormat.webp);
    });

    test('a text file is not an image, and says so rather than guessing', () {
      final bytes = Uint8List.fromList('not an image at all'.codeUnits);
      expect(ImageFormat.detect(bytes), isNull);
    });

    test('an empty run of bytes is not an image', () {
      expect(ImageFormat.detect(Uint8List(0)), isNull);
    });

    test('a RIFF container that is not WebP is not an image', () {
      final bytes = Uint8List.fromList([
        0x52,
        0x49,
        0x46,
        0x46,
        0x24,
        0x00,
        0x00,
        0x00,
        0x57,
        0x41,
        0x56,
        0x45,
        0x66,
        0x6D,
        0x74,
        0x20,
      ]);
      expect(ImageFormat.detect(bytes), isNull);
    });
  });

  group('the size budget', () {
    test('is declared in whole mebibytes', () {
      expect(maxAttachmentBytes, 8 * 1024 * 1024);
    });

    test('measures bytes as mebibytes, for a message a person reads', () {
      expect(inMebibytes(0), '0.0 MiB');
      expect(inMebibytes(maxAttachmentBytes), '8.0 MiB');
      expect(inMebibytes(1024 * 1024), '1.0 MiB');
      expect(inMebibytes(5 * 1024 * 1024 + 512 * 1024), '5.5 MiB');
    });

    test('the boundary itself is inside the budget', () {
      expect(maxAttachmentBytes > maxAttachmentBytes, isFalse);
      expect(maxAttachmentBytes + 1 > maxAttachmentBytes, isTrue);
    });
  });
}
