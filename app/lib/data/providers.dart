library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../core/failure.dart';
import '../core/result.dart';
import '../domain/repositories.dart';

class LocalHashEmbeddingProvider implements EmbeddingProvider {
  LocalHashEmbeddingProvider({this.dimensions = 512});

  @override
  String get providerId => 'local-hash-$dimensions';

  @override
  final int dimensions;

  static final RegExp _token = RegExp(r"[a-z0-9']+");

  @override
  Future<Result<Float32List>> embedOne(String text) async =>
      Ok(_vectorize(text));

  @override
  Future<Result<List<Float32List>>> embed(List<String> texts) async =>
      Ok(texts.map(_vectorize).toList(growable: false));

  Float32List _vectorize(String text) {
    final vector = Float32List(dimensions);
    final tokens = _token
        .allMatches(text.toLowerCase())
        .map((m) => m.group(0)!)
        .toList();
    if (tokens.isEmpty) return vector;

    for (final token in tokens) {
      final hash = _fnv1a(token);

      final sign = (hash & 1) == 0 ? 1.0 : -1.0;
      vector[hash % dimensions] += sign;
    }

    var norm = 0.0;
    for (var i = 0; i < vector.length; i++) {
      vector[i] = vector[i] == 0
          ? 0
          : (vector[i].isNegative ? -1 : 1) *
                (1 + math.log(1 + vector[i].abs()));
      norm += vector[i] * vector[i];
    }
    if (norm > 0) {
      final inverse = 1 / math.sqrt(norm);
      for (var i = 0; i < vector.length; i++) {
        vector[i] *= inverse;
      }
    }
    return vector;
  }

  int _fnv1a(String token) {
    var hash = 0x811c9dc5;
    for (var i = 0; i < token.length; i++) {
      hash ^= token.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash;
  }
}

class HttpEmbeddingProvider implements EmbeddingProvider {
  HttpEmbeddingProvider({
    required this.model,
    required this.baseUrl,
    required this.apiKey,
    required this.dimensions,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String model;

  final String baseUrl;

  @override
  final int dimensions;

  final String apiKey;
  final http.Client _client;

  @override
  String get providerId => 'http:$model';

  @override
  Future<Result<Float32List>> embedOne(String text) async {
    final result = await embed([text]);
    return result.flatMap(
      (vectors) => vectors.isEmpty
          ? const Err(ProviderFailure('embedding response contained no data'))
          : Ok(vectors.first),
    );
  }

  @override
  Future<Result<List<Float32List>>> embed(List<String> texts) async {
    if (texts.isEmpty) return const Ok(<Float32List>[]);
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/embeddings'),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'model': model, 'input': texts}),
      );

      if (response.statusCode == 401 || response.statusCode == 403) {
        return const Err(InvalidKeyFailure('embeddings endpoint returned 401'));
      }
      if (response.statusCode == 429) {
        return Err(
          RateLimitedFailure(retryAfter: _retryAfter(response.headers)),
        );
      }
      if (response.statusCode >= 500) {
        return Err(
          NetworkFailure('embeddings endpoint returned ${response.statusCode}'),
        );
      }
      if (response.statusCode != 200) {
        return Err(
          ProviderFailure(
            'embeddings endpoint returned ${response.statusCode}',
          ),
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, Object?>) {
        return const Err(ProviderFailure('unexpected embeddings payload'));
      }
      final data = decoded['data'];
      if (data is! List) {
        return const Err(
          ProviderFailure('embeddings payload has no data list'),
        );
      }

      final vectors = <Float32List>[];
      for (final entry in data) {
        if (entry is! Map<String, Object?>) {
          return const Err(ProviderFailure('embedding entry is not an object'));
        }
        final values = entry['embedding'];
        if (values is! List) {
          return const Err(ProviderFailure('embedding entry has no vector'));
        }
        final vector = Float32List(values.length);
        for (var i = 0; i < values.length; i++) {
          final value = values[i];
          if (value is! num) {
            return const Err(
              ProviderFailure('embedding contained a non-number'),
            );
          }
          vector[i] = value.toDouble();
        }
        if (vector.length != dimensions) {
          return Err(
            EmbeddingMismatchFailure(
              'expected $dimensions dimensions, got ${vector.length}',
            ),
          );
        }
        vectors.add(vector);
      }
      if (vectors.length != texts.length) {
        return Err(
          ProviderFailure(
            'asked for ${texts.length} embeddings, got ${vectors.length}',
          ),
        );
      }
      return Ok(vectors);
    } on Object catch (error) {
      return Err(NetworkFailure(error.toString()));
    }
  }

  Duration? _retryAfter(Map<String, String> headers) {
    final raw = headers['retry-after'];
    if (raw == null) return null;
    final seconds = int.tryParse(raw);
    return seconds == null ? null : Duration(seconds: seconds);
  }
}

class OpenAiCompatibleLlmProvider implements LlmProvider {
  OpenAiCompatibleLlmProvider({
    required this.model,
    required this.baseUrl,
    required this.apiKey,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String model;

  final String baseUrl;

  final String apiKey;
  final http.Client _client;

  @override
  String get providerId => 'http:$model';

  @override
  Future<bool> isConfigured() async => apiKey.isNotEmpty;

  @override
  Stream<Result<String>> streamCompletion(String prompt) async* {
    http.Response response;
    try {
      response = await _client.post(
        Uri.parse('$baseUrl/chat/completions'),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': model,
          'stream': false,
          'temperature': 0,
          'messages': [
            {'role': 'user', 'content': prompt},
          ],
        }),
      );
    } on Object catch (error) {
      yield Err(NetworkFailure(error.toString()));
      return;
    }

    if (response.statusCode == 401 || response.statusCode == 403) {
      yield const Err(InvalidKeyFailure('chat endpoint returned 401'));
      return;
    }
    if (response.statusCode == 429) {
      yield const Err(RateLimitedFailure());
      return;
    }
    if (response.statusCode != 200) {
      yield Err(
        ProviderFailure('chat endpoint returned ${response.statusCode}'),
      );
      return;
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, Object?>) {
        yield const Err(ProviderFailure('unexpected chat payload'));
        return;
      }
      final choices = decoded['choices'];
      if (choices is! List || choices.isEmpty) {
        yield const Err(ProviderFailure('chat payload had no choices'));
        return;
      }
      final first = choices.first;
      if (first is! Map<String, Object?>) {
        yield const Err(ProviderFailure('chat choice was not an object'));
        return;
      }
      final message = first['message'];
      if (message is! Map<String, Object?>) {
        yield const Err(ProviderFailure('chat choice had no message'));
        return;
      }
      final content = message['content'];
      if (content is! String) {
        yield const Err(ProviderFailure('chat message had no text'));
        return;
      }
      yield Ok(content);
    } on Object catch (error) {
      yield Err(ProviderFailure(error.toString()));
    }
  }
}

class UnconfiguredLlmProvider implements LlmProvider {
  const UnconfiguredLlmProvider([this.reason = 'no API key configured']);

  final String reason;

  @override
  String get providerId => 'unconfigured';

  @override
  Future<bool> isConfigured() async => false;

  @override
  Stream<Result<String>> streamCompletion(String prompt) async* {
    yield Err(InvalidKeyFailure(reason));
  }
}
