library;

class SseEvent {
  const SseEvent(this.data);

  final String data;

  bool get isDone => data.trim() == '[DONE]';

  @override
  String toString() => 'SseEvent(${data.length} chars)';
}

class SseParser {
  final StringBuffer _pending = StringBuffer();

  int get pendingLength => _pending.length;

  List<SseEvent> add(String chunk) {
    _pending.write(chunk);
    final buffered = _pending.toString();
    final lines = buffered.split('\n');

    final remainder = lines.removeLast();
    _pending
      ..clear()
      ..write(remainder);

    final events = <SseEvent>[];
    for (final rawLine in lines) {
      final line = rawLine.endsWith('\r')
          ? rawLine.substring(0, rawLine.length - 1)
          : rawLine;
      if (line.isEmpty) continue;
      if (line.startsWith(':')) continue;
      if (!line.startsWith('data:')) continue;

      var payload = line.substring('data:'.length);
      if (payload.startsWith(' ')) payload = payload.substring(1);
      if (payload.trim().isEmpty) continue;
      events.add(SseEvent(payload));
    }
    return events;
  }

  List<SseEvent> flush() {
    if (_pending.isEmpty) return const <SseEvent>[];
    final line = _pending.toString();
    _pending.clear();
    if (!line.startsWith('data:')) return const <SseEvent>[];
    var payload = line.substring('data:'.length);
    if (payload.startsWith(' ')) payload = payload.substring(1);
    if (payload.trim().isEmpty) return const <SseEvent>[];
    return [SseEvent(payload)];
  }
}

String deltaTextOf(Map<String, Object?> chunkJson) {
  final choices = chunkJson['choices'];
  if (choices is! List || choices.isEmpty) return '';
  final first = choices.first;
  if (first is! Map<String, Object?>) return '';

  final container = first['delta'] ?? first['message'];
  if (container is! Map<String, Object?>) return '';
  final content = container['content'];
  return content is String ? content : '';
}
