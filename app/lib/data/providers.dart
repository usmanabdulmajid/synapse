library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;

import 'stemmer.dart';

import 'package:synapse_core/synapse_core.dart';

import '../core/failure.dart';
import '../core/result.dart';
import '../domain/repositories.dart';
import 'sse.dart';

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
    http.StreamedResponse response;
    try {
      final request =
          http.Request('POST', Uri.parse('$baseUrl/chat/completions'))
            ..headers['Authorization'] = 'Bearer $apiKey'
            ..headers['Content-Type'] = 'application/json'
            ..headers['Accept'] = 'text/event-stream'
            ..body = jsonEncode({
              'model': model,
              'stream': true,
              'temperature': 0,
              'messages': [
                {'role': 'user', 'content': prompt},
              ],
            });
      response = await _client.send(request);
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

    final parser = SseParser();
    var emittedAnyText = false;

    try {
      await for (final bytes in response.stream) {
        final text = utf8.decode(bytes, allowMalformed: true);
        for (final event in parser.add(text)) {
          if (event.isDone) return;
          final piece = _contentOf(event.data);
          if (piece.isEmpty) continue;
          emittedAnyText = true;
          yield Ok(piece);
        }
      }

      for (final event in parser.flush()) {
        if (event.isDone) return;
        final piece = _contentOf(event.data);
        if (piece.isNotEmpty) {
          emittedAnyText = true;
          yield Ok(piece);
        }
      }
    } on Object catch (error) {
      yield Err(NetworkFailure(error.toString()));
      return;
    }

    if (!emittedAnyText) {
      yield const Err(
        ProviderFailure('the stream completed without producing any text'),
      );
    }
  }

  String _contentOf(String data) {
    try {
      final decoded = jsonDecode(data);
      if (decoded is! Map<String, Object?>) return '';
      return deltaTextOf(decoded);
    } on FormatException {
      return '';
    }
  }
}

class ExtractiveLlmProvider implements LlmProvider {
  const ExtractiveLlmProvider();

  @override
  String get providerId => 'extractive-demo';

  @override
  Future<bool> isConfigured() async => true;

  @override
  Stream<Result<String>> streamCompletion(String prompt) async* {
    final extraction = _bestSentence(prompt);
    if (extraction == null) {
      yield const Ok(notInNotesSentinel);
      return;
    }

    final text = '${extraction.sentence} [${extraction.marker}]';
    const step = 12;
    for (var i = 0; i < text.length; i += step) {
      final end = i + step < text.length ? i + step : text.length;
      yield Ok(text.substring(i, end));
    }
  }

  _Extraction? _bestSentence(String prompt) {
    final questionIndex = prompt.lastIndexOf('Question:');
    final question = questionIndex < 0
        ? ''
        : prompt.substring(questionIndex + 'Question:'.length);
    final questionWords = _contentWords(question);
    if (questionWords.isEmpty) return null;

    const requiredOverlap = 1;

    _Extraction? best;
    var bestScore = 0.0;

    for (final (index, passage) in _passagesOf(prompt).indexed) {
      final marker = index + 1;

      for (final (position, sentence) in _sentences(passage).indexed) {
        final sentenceWords = _contentWords(sentence);
        if (sentenceWords.isEmpty) continue;
        final overlap = _sharedRootCount(questionWords, sentenceWords);
        if (overlap < requiredOverlap) continue;

        final score = overlap * 1000000.0 - position * 1000.0 + sentence.length;
        if (score > bestScore) {
          bestScore = score;
          best = _Extraction(sentence.trim(), marker);
        }
      }
    }
    return best;
  }

  @visibleForTesting
  static List<String> passagesOf(String prompt) => _passagesOf(prompt);

  @visibleForTesting
  static Set<String> contentWordsOf(String text) => _contentWords(text);

  @visibleForTesting
  static int rootOverlap(Set<String> a, Set<String> b) =>
      _sharedRootCount(a, b);

  static List<String> _passagesOf(String prompt) {
    final passages = <int, String>{};
    int? current;
    final buffer = StringBuffer();

    void flush() {
      final marker = current;
      if (marker != null) passages[marker] = buffer.toString().trim();
      buffer.clear();
    }

    for (final line in prompt.split('\n')) {
      if (line.startsWith('Question:')) break;

      final match = RegExp(r'^\[(\d+)\]\s?(.*)$').firstMatch(line);
      if (match != null) {
        flush();
        current = int.tryParse(match.group(1) ?? '');
        buffer.write(match.group(2) ?? '');
        continue;
      }
      if (current != null) {
        buffer
          ..write('\n')
          ..write(line);
      }
    }
    flush();

    final ordered = passages.keys.toList()..sort();
    return [for (final marker in ordered) passages[marker]!];
  }

  static int _sharedRootCount(Set<String> question, Set<String> sentence) {
    final sentenceStems = {for (final w in sentence) stemOf(w)};
    var shared = 0;
    for (final q in question) {
      if (sentenceStems.contains(stemOf(q))) shared++;
    }
    return shared;
  }

  static Set<String> _contentWords(String text) =>
      RegExp(r"[a-z0-9']+")
          .allMatches(text.toLowerCase())
          .map((m) => m.group(0)!)
          .where((w) => w.length > 2 && !_stopwords.contains(w))
          .toSet();

  static const Set<String> _stopwords = {
    'the',
    'and',
    'are',
    'was',
    'were',
    'for',
    'from',
    'with',
    'that',
    'this',
    'these',
    'those',
    'what',
    'when',
    'where',
    'which',
    'who',
    'whom',
    'why',
    'how',
    'does',
    'did',
    'doing',
    'done',
    'can',
    'could',
    'should',
    'would',
    'there',
    'here',
    'about',
    'into',
    'over',
    'under',
    'our',
    'your',
    'their',
    'its',
    'his',
    'her',
    'them',
    'they',
    'you',
    'not',
    'but',
    'any',
    'all',
    'some',
    'more',
    'most',
    'much',
    'many',
    'than',
    'then',
    'also',
    'have',
    'has',
    'had',
    'been',
    'being',
    'will',
    'shall',
    'may',
    'might',
    'must',
    'explain',
    'tell',
    'give',
    'show',
    'know',
    'get',
    'got',
    'put',
    'say',
    'said',
    'use',
    'used',
    'using',
    'one',
    'two',
    'out',
    'off',
    'own',
    'same',
    'other',
    'such',
    'only',
    'just',
    'very',
    'too',
    'because',
    'before',
    'after',
    'between',
    'during',
    'through',
    'against',
    'again',
    'further',
  };

  static List<String> _sentences(String text) => text
      .split(RegExp(r'(?<=[.!?])\s+'))
      .where((s) => s.trim().isNotEmpty)
      .toList();
}

class _Extraction {
  const _Extraction(this.sentence, this.marker);

  final String sentence;
  final int marker;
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
