library;

import 'dart:typed_data';

import '../core/result.dart';

abstract interface class TextExtractor {
  String get recogniserId;

  bool get isAvailable;

  Future<Result<ImageText>> extract(Uint8List bytes);
}

class ImageText {
  const ImageText({required this.text, required this.passages});

  final String text;

  final List<RecognisedPassage> passages;

  bool get isEmpty => passages.isEmpty;

  @override
  String toString() =>
      'ImageText(${text.length} chars, ${passages.length} passages)';
}

class RecognisedPassage {
  const RecognisedPassage({
    required this.text,
    required this.start,
    required this.end,
  });

  final String text;

  final int start;

  final int end;

  int get length => end - start;

  @override
  bool operator ==(Object other) =>
      other is RecognisedPassage &&
      other.text == text &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(text, start, end);

  @override
  String toString() => 'RecognisedPassage($start..$end, ${text.length} chars)';
}
