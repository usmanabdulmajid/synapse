library;

class CitationValidation {
  const CitationValidation({
    required this.valid,
    required this.unknown,
    required this.uncited,
  });

  final Set<String> valid;

  final Set<String> unknown;

  final Set<String> uncited;

  bool get isGrounded => unknown.isEmpty;

  bool get hasCitations => valid.isNotEmpty;

  bool get isAcceptable => isGrounded && hasCitations;

  @override
  String toString() =>
      'CitationValidation(valid: ${valid.length}, '
      'unknown: ${unknown.length}, uncited: ${uncited.length})';
}

CitationValidation validateCitations({
  required Iterable<String> cited,
  required Iterable<String> retrieved,
}) {
  final retrievedIds = retrieved.toSet();
  final citedIds = cited.toSet();

  return CitationValidation(
    valid: citedIds.intersection(retrievedIds),
    unknown: citedIds.difference(retrievedIds),
    uncited: retrievedIds.difference(citedIds),
  );
}

final RegExp citationMarkerPattern = RegExp(
  r'[\[【［]([0-9０-９][0-9０-９,\s，、]*)[\]】］]',
);

List<int> markersInBracket(String body) {
  final normalized = body
      .replaceAllMapped(
        _fullwidthDigit,
        (match) => String.fromCharCode(
          match[0]!.codeUnitAt(0) - _fullwidthToAsciiOffset,
        ),
      )
      .replaceAll('，', ',')
      .replaceAll('、', ',');

  final markers = <int>[];
  for (final part in normalized.split(RegExp(r'[,\s]+'))) {
    final value = int.tryParse(part.trim());
    if (value != null && value > 0) markers.add(value);
  }
  return markers;
}

final RegExp _fullwidthDigit = RegExp(r'[０-９]');

const int _fullwidthToAsciiOffset = 0xFEE0;

List<int> extractNumericMarkers(String answer) {
  final markers = <int>[];
  for (final match in citationMarkerPattern.allMatches(answer)) {
    final body = match.group(1);
    if (body == null) continue;
    markers.addAll(markersInBracket(body));
  }
  return markers;
}
