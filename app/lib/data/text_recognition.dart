library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import '../core/failure.dart';
import '../core/result.dart';
import '../domain/text_extraction.dart';

class SubstituteTextExtractor implements TextExtractor {
  const SubstituteTextExtractor();

  static const String chunkType = 'syTx';

  @override
  String get recogniserId => 'substitute-image-text';

  @override
  bool get isAvailable => true;

  @override
  Future<Result<ImageText>> extract(Uint8List bytes) async {
    if (!_isPng(bytes)) {
      return Err(
        TextRecognitionFailure(
          'That file is not an image this app can read text from.',
          recogniserId: recogniserId,
        ),
      );
    }

    final payload = _findChunk(bytes, chunkType);
    if (payload == null) {
      return const Ok(ImageText(text: '', passages: <RecognisedPassage>[]));
    }

    final String text;
    try {
      text = utf8.decode(payload, allowMalformed: false);
    } on FormatException catch (error) {
      return Err(
        TextRecognitionFailure(
          'The text in that image could not be read: ${error.message}.',
          recogniserId: recogniserId,
        ),
      );
    }

    if (text.trim().isEmpty) {
      return const Ok(ImageText(text: '', passages: <RecognisedPassage>[]));
    }

    final passages = <RecognisedPassage>[];
    var cursor = 0;
    for (final part in text.split('\n\n')) {
      final start = cursor;

      cursor = math.min(start + part.length + 2, text.length);
      final trimmed = part.trim();
      if (trimmed.isEmpty) continue;
      final lead = part.length - part.trimLeft().length;
      passages.add(
        RecognisedPassage(
          text: trimmed,
          start: start + lead,
          end: start + lead + trimmed.length,
        ),
      );
    }
    if (passages.isEmpty) {
      return const Ok(ImageText(text: '', passages: <RecognisedPassage>[]));
    }
    return Ok(ImageText(text: text, passages: passages));
  }

  static bool _isPng(Uint8List bytes) {
    const signature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
    if (bytes.length < signature.length) return false;
    for (var i = 0; i < signature.length; i++) {
      if (bytes[i] != signature[i]) return false;
    }
    return true;
  }

  static Uint8List? _findChunk(Uint8List bytes, String type) {
    final wanted = type.codeUnits;
    var cursor = 8;
    while (cursor + 12 <= bytes.length) {
      final length = _be32(bytes, cursor);
      if (length < 0 || cursor + 12 + length > bytes.length) return null;
      final typeAt = cursor + 4;
      var matches = true;
      for (var i = 0; i < wanted.length; i++) {
        if (bytes[typeAt + i] != wanted[i]) {
          matches = false;
          break;
        }
      }
      if (matches) {
        return Uint8List.sublistView(
          bytes,
          typeAt + wanted.length,
          typeAt + wanted.length + length,
        );
      }
      cursor = typeAt + wanted.length + length + 4;
    }
    return null;
  }

  static int _be32(Uint8List bytes, int at) =>
      (bytes[at] << 24) |
      (bytes[at + 1] << 16) |
      (bytes[at + 2] << 8) |
      bytes[at + 3];
}
