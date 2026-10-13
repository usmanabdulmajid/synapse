library;

import 'dart:typed_data';

import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/domain/repositories.dart';

class MeaningEmbedder implements EmbeddingProvider {
  static const noteId = 'kettle';

  static const noteBody = 'The kettle must not be filled past its seam.';

  static const otherId = 'taxes';

  static const otherBody = 'Quarterly taxes are due in April.';

  static const paraphrase = 'Overfilling scalds badly';

  @override
  String get providerId => 'declared-meaning';

  @override
  int get dimensions => 3;

  @override
  Future<Result<Float32List>> embedOne(String text) async => Ok(_vector(text));

  @override
  Future<Result<List<Float32List>>> embed(List<String> texts) async =>
      Ok([for (final text in texts) _vector(text)]);

  Float32List _vector(String text) {
    if (text.contains('kettle') || text.contains('Overfilling')) {
      return Float32List.fromList(<double>[1, 0, 0]);
    }
    return Float32List.fromList(<double>[0, 1, 0]);
  }
}
