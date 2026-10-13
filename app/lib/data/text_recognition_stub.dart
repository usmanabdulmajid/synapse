library;

import 'dart:typed_data';

import '../core/result.dart';
import '../domain/text_extraction.dart';

class AbsentTextExtractor implements TextExtractor {
  const AbsentTextExtractor();

  @override
  String get recogniserId => 'no-image-text-recogniser';

  @override
  bool get isAvailable => false;

  @override
  Future<Result<ImageText>> extract(Uint8List bytes) async =>
      const Ok(ImageText(text: '', passages: <RecognisedPassage>[]));
}

TextExtractor platformTextExtractor() => const AbsentTextExtractor();
