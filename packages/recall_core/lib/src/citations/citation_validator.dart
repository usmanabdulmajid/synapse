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

List<int> extractNumericMarkers(String answer) {
  final markers = <int>[];
  for (final match in _markerPattern.allMatches(answer)) {
    final body = match.group(1);
    if (body == null) continue;
    for (final part in body.split(',')) {
      final value = int.tryParse(part.trim());
      if (value != null && value > 0) markers.add(value);
    }
  }
  return markers;
}

final RegExp _markerPattern = RegExp(r'\[([0-9][0-9,\s]*)\]');
