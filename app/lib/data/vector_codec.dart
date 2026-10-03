library;

import 'dart:typed_data';

const int _bytesPerFloat = 4;

Uint8List encodeVector(Float32List vector) {
  final bytes = ByteData(vector.length * _bytesPerFloat);
  for (var i = 0; i < vector.length; i++) {
    bytes.setFloat32(i * _bytesPerFloat, vector[i], Endian.little);
  }
  return bytes.buffer.asUint8List();
}

Float32List? decodeVector(Uint8List bytes) {
  if (bytes.isEmpty || bytes.length % _bytesPerFloat != 0) return null;
  final view = ByteData.sublistView(bytes);
  final vector = Float32List(bytes.length ~/ _bytesPerFloat);
  for (var i = 0; i < vector.length; i++) {
    vector[i] = view.getFloat32(i * _bytesPerFloat, Endian.little);
  }
  return vector;
}
