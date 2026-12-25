library;

import 'dart:typed_data';

enum ImageFormat {
  png('image/png', 'PNG'),

  jpeg('image/jpeg', 'JPEG'),

  gif('image/gif', 'GIF'),

  webp('image/webp', 'WebP');

  const ImageFormat(this.mimeType, this.label);

  final String mimeType;

  final String label;

  static ImageFormat? detect(Uint8List bytes) {
    if (_matches(bytes, _png, 0)) return ImageFormat.png;
    if (_matches(bytes, _jpeg, 0)) return ImageFormat.jpeg;
    if (bytes.length >= 6 &&
        _matches(bytes, _gif, 0) &&
        (bytes[4] == _ascii7 || bytes[4] == _ascii9) &&
        bytes[5] == _asciiA) {
      return ImageFormat.gif;
    }

    if (_matches(bytes, _riff, 0) && _matches(bytes, _webp, 8)) {
      return ImageFormat.webp;
    }
    return null;
  }

  static bool _matches(Uint8List bytes, List<int> signature, int offset) {
    if (bytes.length < offset + signature.length) return false;
    for (var i = 0; i < signature.length; i++) {
      if (bytes[offset + i] != signature[i]) return false;
    }
    return true;
  }

  static const List<int> _png = [
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
  ];
  static const List<int> _jpeg = [0xFF, 0xD8, 0xFF];
  static const List<int> _gif = [0x47, 0x49, 0x46, 0x38];
  static const List<int> _riff = [0x52, 0x49, 0x46, 0x46];
  static const List<int> _webp = [0x57, 0x45, 0x42, 0x50];

  static const int _ascii7 = 0x37;

  static const int _ascii9 = 0x39;

  static const int _asciiA = 0x61;
}

const int maxAttachmentBytes = 8 * 1024 * 1024;

String inMebibytes(int bytes) {
  final mebibytes = bytes / (1024 * 1024);
  return '${mebibytes.toStringAsFixed(1)} MiB';
}
