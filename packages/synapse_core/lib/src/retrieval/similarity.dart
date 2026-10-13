library;

import 'dart:math' as math;

double dotProduct(List<double> a, List<double> b) {
  _requireSameLength(a, b);
  var sum = 0.0;
  for (var i = 0; i < a.length; i++) {
    sum += a[i] * b[i];
  }
  return sum;
}

double magnitude(List<double> v) {
  var sum = 0.0;
  for (var i = 0; i < v.length; i++) {
    sum += v[i] * v[i];
  }
  return math.sqrt(sum);
}

double cosineSimilarity(List<double> a, List<double> b) {
  _requireSameLength(a, b);
  final denominator = magnitude(a) * magnitude(b);
  if (denominator == 0) return 0;
  return dotProduct(a, b) / denominator;
}

List<double> normalized(List<double> v) {
  final mag = magnitude(v);
  if (mag == 0) return List<double>.filled(v.length, 0);
  return List<double>.generate(v.length, (i) => v[i] / mag, growable: false);
}

void _requireSameLength(List<double> a, List<double> b) {
  if (a.length != b.length) {
    throw ArgumentError(
      'Vector length mismatch: ${a.length} vs ${b.length}. '
      'Mixing vectors from different embedding models?',
    );
  }
}
