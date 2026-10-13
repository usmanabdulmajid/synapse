library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/sse.dart';

const _delta = '{"choices":[{"delta":{"content":"hello"}}]}';

void main() {
  group('SseParser', () {
    test('parses a complete event', () {
      final events = SseParser().add('data: $_delta\n\n');

      expect(events, hasLength(1));
      expect(events.single.data, _delta);
    });

    test('holds back a partial line until the rest arrives', () {
      final parser = SseParser();

      final first = parser.add('data: {"cho');
      expect(first, isEmpty);
      expect(parser.pendingLength, greaterThan(0));

      final second = parser.add('ices":[]}\n\n');
      expect(second, hasLength(1));
      expect(second.single.data, '{"choices":[]}');
    });

    test('parses several events from one chunk', () {
      final events = SseParser().add(
        'data: one\n\ndata: two\n\ndata: three\n\n',
      );

      expect(events.map((e) => e.data), ['one', 'two', 'three']);
    });

    test('ignores keep-alive comments', () {
      final events = SseParser().add(': ping\n\ndata: real\n\n');

      expect(events.map((e) => e.data), ['real']);
    });

    test('ignores non-data fields', () {
      final events = SseParser().add(
        'event: message\nid: 42\nretry: 1000\ndata: payload\n\n',
      );

      expect(events.map((e) => e.data), ['payload']);
    });

    test('recognises the DONE sentinel', () {
      final events = SseParser().add('data: [DONE]\n\n');

      expect(events.single.isDone, isTrue);
    });

    test('handles CRLF line endings', () {
      final events = SseParser().add('data: crlf\r\n\r\n');

      expect(events.single.data, 'crlf');
    });

    test('handles a payload without the optional space after the colon', () {
      final events = SseParser().add('data:tight\n\n');

      expect(events.single.data, 'tight');
    });

    test('decodes a multi-byte character split across chunks', () {
      final parser = SseParser();
      final whole = 'data: {"t":"café"}\n\n';
      final split = whole.indexOf('é');

      expect(parser.add(whole.substring(0, split)), isEmpty);
      final events = parser.add(whole.substring(split));

      expect(events.single.data, contains('caf'));
    });

    test('flush recovers an unterminated final event', () {
      final parser = SseParser();

      expect(parser.add('data: last'), isEmpty);
      final flushed = parser.flush();

      expect(flushed.single.data, 'last');
      expect(parser.flush(), isEmpty, reason: 'flush must not repeat itself');
    });
  });

  group('deltaTextOf', () {
    test('extracts streamed content', () {
      expect(
        deltaTextOf({
          'choices': [
            {
              'delta': {'content': 'hello'},
            },
          ],
        }),
        'hello',
      );
    });

    test('returns empty for the role-only first chunk', () {
      expect(
        deltaTextOf({
          'choices': [
            {
              'delta': {'role': 'assistant'},
            },
          ],
        }),
        '',
      );
    });

    test('accepts a non-streaming message shape', () {
      expect(
        deltaTextOf({
          'choices': [
            {
              'message': {'content': 'full answer'},
            },
          ],
        }),
        'full answer',
      );
    });

    test('returns empty for malformed payloads instead of throwing', () {
      final malformed = <Map<String, Object?>>[
        <String, Object?>{},
        <String, Object?>{'choices': <Object?>[]},
        <String, Object?>{'choices': 'not a list'},
        <String, Object?>{
          'choices': <Object?>[42],
        },
        <String, Object?>{
          'choices': <Object?>[<String, Object?>{}],
        },
        <String, Object?>{
          'choices': <Object?>[
            <String, Object?>{'delta': 'not a map'},
          ],
        },
        <String, Object?>{
          'choices': <Object?>[
            <String, Object?>{'delta': <String, Object?>{}},
          ],
        },
      ];
      for (final payload in malformed) {
        expect(deltaTextOf(payload), '');
      }
    });
  });
}
