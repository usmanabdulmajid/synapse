library;

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../domain/text_extraction.dart';

ImageText imageTextFromRecognised({
  required String text,
  required List<TextBlock> blocks,
}) {
  if (text.trim().isEmpty) {
    return const ImageText(text: '', passages: <RecognisedPassage>[]);
  }

  final located = _passagesFromBlocks(text, blocks);
  return ImageText(
    text: text,
    passages: located.isNotEmpty ? located : _paragraphPassages(text),
  );
}

List<RecognisedPassage> _passagesFromBlocks(
  String text,
  List<TextBlock> blocks,
) {
  final passages = <RecognisedPassage>[];
  var cursor = 0;
  for (final block in blocks) {
    final raw = block.text;
    if (raw.trim().isEmpty) continue;

    final at = text.indexOf(raw, cursor);
    if (at < 0) continue;
    cursor = at + raw.length;
    final span = _trimmed(text, at, cursor);
    if (span == null) continue;
    passages.add(span);
  }
  return passages;
}

List<RecognisedPassage> _paragraphPassages(String text) {
  final passages = <RecognisedPassage>[];
  final separator = RegExp(r'\n\s*\n');
  var start = 0;
  for (final match in separator.allMatches(text)) {
    final span = _trimmed(text, start, match.start);
    if (span != null) passages.add(span);
    start = match.end;
  }
  final last = _trimmed(text, start, text.length);
  if (last != null) passages.add(last);

  if (passages.isEmpty) {
    final whole = _trimmed(text, 0, text.length);
    if (whole != null) passages.add(whole);
  }
  return passages;
}

RecognisedPassage? _trimmed(String text, int start, int end) {
  var from = start;
  var to = end;
  while (from < to && _isSpace(text.codeUnitAt(from))) {
    from++;
  }
  while (to > from && _isSpace(text.codeUnitAt(to - 1))) {
    to--;
  }
  if (from >= to) return null;
  return RecognisedPassage(
    text: text.substring(from, to),
    start: from,
    end: to,
  );
}

bool _isSpace(int unit) =>
    unit == 0x20 || unit == 0x09 || unit == 0x0A || unit == 0x0D;
