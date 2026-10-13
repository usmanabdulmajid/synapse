library;

import 'dart:convert';
import 'dart:typed_data';

Uint8List tinyPng() {
  final ihdr = _be32(2) + _be32(2) + [8, 6, 0, 0, 0];
  final raw = <int>[];
  for (var y = 0; y < 2; y++) {
    raw.add(0);
    for (var x = 0; x < 2; x++) {
      raw.addAll([0xFF, 0x00, 0x00, 0xFF]);
    }
  }
  return Uint8List.fromList([
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
    ..._chunk('IHDR', ihdr),
    ..._chunk('IDAT', _zlibStored(raw)),
    ..._chunk('IEND', const []),
  ]);
}

Uint8List notAnImage() =>
    Uint8List.fromList('This is a text file, not a picture.'.codeUnits);

const String recognisedTextChunkType = 'syTx';

Uint8List pngWithText(String text) {
  final base = tinyPng();
  final textChunk = _chunk(recognisedTextChunkType, utf8.encode(text));

  const iendAndLength = 12;
  return Uint8List.fromList([
    ...base.sublist(0, base.length - iendAndLength),
    ...textChunk,
    ...base.sublist(base.length - iendAndLength),
  ]);
}

class TextPayload {
  const TextPayload({required this.start, required this.end});

  final int start;

  final int end;
}

TextPayload textPayloadIn(Uint8List bytes) {
  final marker = recognisedTextChunkType.codeUnits;
  for (var i = 0; i + marker.length + 4 <= bytes.length; i++) {
    var matches = true;
    for (var j = 0; j < marker.length; j++) {
      if (bytes[i + j] != marker[j]) {
        matches = false;
        break;
      }
    }
    if (!matches) continue;
    final length =
        (bytes[i - 4] << 24) |
        (bytes[i - 3] << 16) |
        (bytes[i - 2] << 8) |
        (bytes[i - 1]);
    return TextPayload(
      start: i + marker.length,
      end: i + marker.length + length,
    );
  }
  throw StateError('no $recognisedTextChunkType chunk in these bytes');
}

String imageTextIn(Uint8List bytes) {
  final payload = textPayloadIn(bytes);
  return utf8.decode(bytes.sublist(payload.start, payload.end));
}

Uint8List pngOfLength(int length) {
  final bytes = Uint8List(length);
  bytes.setRange(0, 8, tinyPng().sublist(0, 8));
  return bytes;
}

List<int> _be32(int value) => [
  (value >> 24) & 0xFF,
  (value >> 16) & 0xFF,
  (value >> 8) & 0xFF,
  value & 0xFF,
];

List<int> _chunk(String type, List<int> data) {
  final typed = <int>[...type.codeUnits, ...data];
  return [..._be32(data.length), ...typed, ..._be32(_crc32(typed))];
}

int _crc32(List<int> bytes) {
  var crc = 0xFFFFFFFF;
  for (final byte in bytes) {
    crc ^= byte;
    for (var i = 0; i < 8; i++) {
      crc = (crc & 1) == 1 ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
    }
  }
  return crc ^ 0xFFFFFFFF;
}

List<int> _zlibStored(List<int> data) {
  final complement = (~data.length) & 0xFFFF;
  final out = <int>[
    0x78,
    0x01,
    0x01,
    data.length & 0xFF,
    (data.length >> 8) & 0xFF,
    complement & 0xFF,
    (complement >> 8) & 0xFF,
    ...data,
  ];
  var a = 1;
  var b = 0;
  for (final byte in data) {
    a = (a + byte) % 65521;
    b = (b + a) % 65521;
  }
  out.addAll(_be32((b << 16) | a));
  return out;
}
