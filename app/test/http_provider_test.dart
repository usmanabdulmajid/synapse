import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:synapse_app/data/providers.dart';

class _ChunkedClient extends http.BaseClient {
  _ChunkedClient(this.response);

  final http.StreamedResponse response;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async =>
      response;
}

void main() {
  test(
    'streamed text decodes a multibyte character split across chunks',
    () async {
      final line =
          'data: ${jsonEncode({
            'choices': [
              {
                'delta': {'content': 'café 😀'},
              },
            ],
          })}\n\n';
      final bytes = utf8.encode(line);
      final split = bytes.indexOf(0xC3) + 1;
      final client = _ChunkedClient(
        http.StreamedResponse(
          Stream.fromIterable([bytes.sublist(0, split), bytes.sublist(split)]),
          200,
          headers: {'content-type': 'text/event-stream'},
        ),
      );
      final provider = OpenAiCompatibleLlmProvider(
        model: 'test-model',
        baseUrl: 'https://example.test',
        apiKey: 'test-key',
        client: client,
      );

      final chunks = await provider.streamCompletion('question').toList();
      final answer = chunks.map((chunk) => chunk.valueOrNull ?? '').join();

      expect(answer, 'café 😀');
      expect(chunks.every((chunk) => chunk.failureOrNull == null), isTrue);
    },
  );
}
