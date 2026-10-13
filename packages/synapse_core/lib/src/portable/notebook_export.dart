library;

import 'dart:convert';

const String notebookExportFormat = 'synapse-notebook';

const int notebookExportFormatVersion = 1;

const String notebookExportAttachments = 'not-included';

const String notebookExportMarker = '<!-- synapse-notebook-export -->';

class PortableNote {
  const PortableNote({
    required this.id,
    required this.body,
    required this.updatedAt,
    this.title = '',
    this.createdAt,
    this.tags = const <String>[],
    this.notebookId,
    this.images = const <PortableImage>[],
    this.unreadableImages = 0,
  });

  final String id;

  final String title;

  final String body;

  final DateTime? createdAt;

  final DateTime updatedAt;

  final List<String> tags;

  final String? notebookId;

  final List<PortableImage> images;

  final int unreadableImages;

  @override
  bool operator ==(Object other) =>
      other is PortableNote &&
      other.id == id &&
      other.title == title &&
      other.body == body &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt &&
      _listsEqual(other.tags, tags) &&
      other.notebookId == notebookId &&
      _listsEqual(other.images, images) &&
      other.unreadableImages == unreadableImages;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    body,
    createdAt,
    updatedAt,
    Object.hashAll(tags),
    notebookId,
    Object.hashAll(images),
    unreadableImages,
  );

  @override
  String toString() =>
      'PortableNote($id, "${title.isEmpty ? body.split('\n').first : title}")';
}

class PortableImage {
  const PortableImage({
    required this.id,
    required this.mimeType,
    required this.byteLength,
    this.description,
  });

  final String id;

  final String mimeType;

  final int byteLength;

  final String? description;

  @override
  bool operator ==(Object other) =>
      other is PortableImage &&
      other.id == id &&
      other.mimeType == mimeType &&
      other.byteLength == byteLength &&
      other.description == description;

  @override
  int get hashCode => Object.hash(id, mimeType, byteLength, description);

  @override
  String toString() => 'PortableImage($id, $mimeType, ${byteLength}B)';
}

class PortableNotebook {
  const PortableNotebook({required this.id, required this.name});

  final String id;

  final String name;

  @override
  bool operator ==(Object other) =>
      other is PortableNotebook && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);

  @override
  String toString() => 'PortableNotebook($id, "$name")';
}

class NotebookExport {
  const NotebookExport({
    required this.notes,
    this.notebooks = const <PortableNotebook>[],
    this.exportedAt,
  });

  final DateTime? exportedAt;

  final List<PortableNotebook> notebooks;

  final List<PortableNote> notes;

  int get imagesNotIncluded =>
      notes.fold(0, (total, note) => total + note.images.length);

  @override
  String toString() =>
      'NotebookExport(${notes.length} notes, ${notebooks.length} notebooks)';
}

class MissingExportField {
  const MissingExportField({required this.field, this.noteId});

  final String field;

  final String? noteId;

  @override
  bool operator ==(Object other) =>
      other is MissingExportField &&
      other.field == field &&
      other.noteId == noteId;

  @override
  int get hashCode => Object.hash(field, noteId);

  @override
  String toString() => noteId == null
      ? 'MissingExportField($field, on the file)'
      : 'MissingExportField($field, on $noteId)';
}

sealed class NotebookExportRead {
  const NotebookExportRead();
}

final class ReadNotebookExport extends NotebookExportRead {
  const ReadNotebookExport({required this.export, this.missing = const []});

  final NotebookExport export;

  final List<MissingExportField> missing;

  @override
  String toString() =>
      'ReadNotebookExport(${export.notes.length} notes, '
      '${missing.length} missing fields)';
}

final class UnreadableNotebookExport extends NotebookExportRead {
  const UnreadableNotebookExport(this.reason);

  final String reason;

  @override
  String toString() => 'UnreadableNotebookExport($reason)';
}

String writeNotebookExport(NotebookExport export) {
  final buffer = StringBuffer()
    ..writeln(notebookExportMarker)
    ..writeln('<!-- format: $notebookExportFormat -->')
    ..writeln('<!-- format-version: $notebookExportFormatVersion -->')
    ..writeln('<!-- attachments: $notebookExportAttachments -->');
  if (export.exportedAt case final at?) {
    buffer.writeln('<!-- exported-at: ${_timestamp(at)} -->');
  }
  buffer
    ..writeln()
    ..writeln('# Synapse notebook export')
    ..writeln()
    ..writeln(_preamble)
    ..writeln()
    ..write(_fenced('json', _manifestJson(export)));

  for (final note in export.notes) {
    buffer
      ..writeln()
      ..write(_fenced('markdown', note.body));
  }
  return buffer.toString();
}

NotebookExportRead readNotebookExport(String text) {
  final lines = text.replaceAll('\r\n', '\n').split('\n');
  var index = 0;
  while (index < lines.length && lines[index].trim().isEmpty) {
    index++;
  }
  if (index >= lines.length || lines[index].trim() != notebookExportMarker) {
    return const UnreadableNotebookExport(
      'This file is not a Synapse notebook export. A Synapse export begins '
      'with its format marker on the first line.',
    );
  }
  index++;

  final header = <String, String>{};
  while (index < lines.length) {
    final match = _headerLine.firstMatch(lines[index].trim());
    if (match == null) break;
    header[match.group(1)!] = match.group(2)!.trim();
    index++;
  }

  final blocks = <_FencedBlock>[];
  while (index < lines.length) {
    final open = _fenceLine.firstMatch(lines[index]);
    if (open == null) {
      index++;
      continue;
    }
    final fence = open.group(1)!;
    final info = open.group(2) ?? '';
    final content = <String>[];
    index++;
    while (index < lines.length && lines[index].trimRight() != fence) {
      content.add(lines[index]);
      index++;
    }
    if (index >= lines.length) {
      return const UnreadableNotebookExport(
        'This export ends inside a fenced block, so the note it was holding is '
        'cut short.',
      );
    }
    index++;
    blocks.add(_FencedBlock(info: info, content: content.join('\n')));
  }

  if (blocks.isEmpty || blocks.first.info != 'json') {
    return const UnreadableNotebookExport(
      'This export has no manifest. A Synapse export holds its manifest in a '
      'JSON block before the first note.',
    );
  }

  final Object? decoded;
  try {
    decoded = jsonDecode(blocks.first.content);
  } on FormatException catch (error) {
    return UnreadableNotebookExport(
      'The manifest of this export is not valid JSON: ${error.message}.',
    );
  }
  if (decoded is! Map) {
    return const UnreadableNotebookExport(
      'The manifest of this export is not a JSON object.',
    );
  }
  final manifest = Map<String, Object?>.from(decoded);
  final missing = <MissingExportField>[];

  final format = manifest['format'];
  if (format == null) {
    missing.add(const MissingExportField(field: 'format'));
  } else if (format != notebookExportFormat) {
    return UnreadableNotebookExport(
      'This file is a "$format" file, not a Synapse notebook export.',
    );
  }

  final version = manifest['formatVersion'];
  if (version == null) {
    missing.add(const MissingExportField(field: 'formatVersion'));
  } else if (version is! int) {
    return const UnreadableNotebookExport(
      'The manifest of this export does not declare a format version.',
    );
  } else if (version > notebookExportFormatVersion) {
    return UnreadableNotebookExport(
      'This file was written by a newer version of the format (format version '
      '$version); this reader understands version $notebookExportFormatVersion.',
    );
  } else if (version < 1) {
    return UnreadableNotebookExport(
      'This file declares format version $version, which is not a version of '
      'this format.',
    );
  }

  final attachments = manifest['attachments'];
  if (attachments == null) {
    missing.add(const MissingExportField(field: 'attachments'));
  } else if (attachments != notebookExportAttachments) {
    return UnreadableNotebookExport(
      'This export carries its images "$attachments", which this reader cannot '
      'read: importing it would drop them without saying so, so it is refused '
      'instead.',
    );
  }

  final exportedAt = _date(manifest['exportedAt']);
  if (!manifest.containsKey('exportedAt')) {
    missing.add(const MissingExportField(field: 'exportedAt'));
  }

  final notebooks = <PortableNotebook>[];
  final notebooksJson = manifest['notebooks'];
  if (!manifest.containsKey('notebooks')) {
    missing.add(const MissingExportField(field: 'notebooks'));
  } else if (notebooksJson is List) {
    for (final entry in notebooksJson) {
      if (entry is! Map) continue;
      final notebook = Map<String, Object?>.from(entry);
      final id = notebook['id'];
      final name = notebook['name'];
      if (id is! String || id.isEmpty) continue;
      notebooks.add(PortableNotebook(id: id, name: name is String ? name : ''));
    }
  }

  final notesJson = manifest['notes'];
  if (notesJson is! List) {
    return const UnreadableNotebookExport(
      'This export has no list of notes in its manifest.',
    );
  }

  final notes = <PortableNote>[];
  for (var position = 0; position < notesJson.length; position++) {
    final entry = notesJson[position];
    if (entry is! Map) {
      return UnreadableNotebookExport(
        'Note ${position + 1} of this export is not an object.',
      );
    }
    final note = Map<String, Object?>.from(entry);

    final id = note['id'];
    if (id is! String || id.trim().isEmpty) {
      return UnreadableNotebookExport(
        'Note ${position + 1} of this export has no id, so an import could not '
        'tell it apart from a note already in your notebook.',
      );
    }

    for (final field in _noteFields) {
      if (!note.containsKey(field)) {
        missing.add(MissingExportField(field: field, noteId: id));
      }
    }

    final title = note['title'];
    final updatedAt = _date(note['updatedAt']) ?? exportedAt ?? _epoch;
    final images = <PortableImage>[];
    final imagesJson = note['images'];
    if (imagesJson is List) {
      for (final raw in imagesJson) {
        if (raw is! Map) continue;
        final image = Map<String, Object?>.from(raw);
        final imageId = image['id'];
        final mimeType = image['mimeType'];
        final byteLength = image['byteLength'];
        if (imageId is! String || mimeType is! String || byteLength is! int) {
          continue;
        }
        final description = image['description'];
        images.add(
          PortableImage(
            id: imageId,
            mimeType: mimeType,
            byteLength: byteLength,
            description: description is String ? description : null,
          ),
        );
      }
    }

    notes.add(
      PortableNote(
        id: id,
        title: title is String ? title : '',
        body: position + 1 < blocks.length ? blocks[position + 1].content : '',
        createdAt: _date(note['createdAt']),
        updatedAt: updatedAt,
        tags: _strings(note['tags']),
        notebookId: _string(note['notebookId']),
        images: images,
        unreadableImages: note['unreadableImages'] is int
            ? note['unreadableImages']! as int
            : 0,
      ),
    );
  }

  final documents = blocks.length - 1;
  if (documents != notes.length) {
    return UnreadableNotebookExport(
      'This export is incomplete: the manifest lists ${notes.length} '
      'note${notes.length == 1 ? '' : 's'} but ${documents} '
      'document${documents == 1 ? '' : 's'}.',
    );
  }

  return ReadNotebookExport(
    export: NotebookExport(
      exportedAt: exportedAt,
      notebooks: notebooks,
      notes: notes,
    ),
    missing: missing,
  );
}

const List<String> _noteFields = [
  'title',
  'createdAt',
  'updatedAt',
  'tags',
  'notebookId',
  'images',
  'unreadableImages',
];

final DateTime _epoch = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

const String _preamble = '''
This file is a whole notebook in plain text. The manifest below lists every note
with its title, its tags, its notebook and its timestamps; the notes themselves
follow it in the same order, one markdown document each. Images are named in the
manifest with their media type and size but are not included: their bytes stay in
the app that wrote them.''';

final RegExp _headerLine = RegExp(r'^<!--\s*([A-Za-z-]+):\s*(.*?)\s*-->$');
final RegExp _fenceLine = RegExp(r'^(`{3,})(.*)$');
final RegExp _backtickRun = RegExp('`+');

class _FencedBlock {
  const _FencedBlock({required this.info, required this.content});

  final String info;

  final String content;

  @override
  String toString() => '_FencedBlock($info, ${content.length} chars)';
}

String _manifestJson(NotebookExport export) {
  final manifest = <String, Object?>{
    'format': notebookExportFormat,
    'formatVersion': notebookExportFormatVersion,
    'attachments': notebookExportAttachments,
    'exportedAt': export.exportedAt == null
        ? null
        : _timestamp(export.exportedAt!),
    'notebooks': [
      for (final notebook in export.notebooks)
        {'id': notebook.id, 'name': notebook.name},
    ],
    'notes': [
      for (final note in export.notes)
        <String, Object?>{
          'id': note.id,
          'title': note.title,
          'createdAt': note.createdAt == null
              ? null
              : _timestamp(note.createdAt!),
          'updatedAt': _timestamp(note.updatedAt),
          'tags': note.tags,
          'notebookId': note.notebookId,
          'images': [
            for (final image in note.images)
              <String, Object?>{
                'id': image.id,
                'mimeType': image.mimeType,
                'byteLength': image.byteLength,
                'description': image.description,
              },
          ],
          'unreadableImages': note.unreadableImages,
        },
    ],
  };
  return const JsonEncoder.withIndent('  ').convert(manifest);
}

String _fenced(String info, String content) {
  final longest = _backtickRun
      .allMatches(content)
      .fold(
        0,
        (longest, match) =>
            match.group(0)!.length > longest ? match.group(0)!.length : longest,
      );
  final fence = '`' * (longest < 3 ? 3 : longest + 1);
  return '$fence$info\n$content\n$fence\n';
}

String _timestamp(DateTime at) => at.toUtc().toIso8601String();

DateTime? _date(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value)?.toUtc();
}

List<String> _strings(Object? value) {
  if (value is! List) return const <String>[];
  return [
    for (final entry in value)
      if (entry is String) entry,
  ];
}

String? _string(Object? value) => value is String ? value : null;

bool _listsEqual<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
