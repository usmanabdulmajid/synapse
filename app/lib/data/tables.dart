library;

import 'package:drift/drift.dart';

@DataClassName('NoteRow')
class Notes extends Table {
  TextColumn get id => text()();

  TextColumn get title => text().withDefault(const Constant(''))();

  TextColumn get body => text()();

  IntColumn get updatedAt => integer()();

  IntColumn get createdAt => integer()();

  IntColumn get revision => integer().withDefault(const Constant(1))();

  TextColumn get notebookId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('NotebookRow')
class Notebooks extends Table {
  TextColumn get id => text()();

  TextColumn get name => text()();

  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('TagRow')
class Tags extends Table {
  TextColumn get id => text()();

  TextColumn get name => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {name},
  ];
}

@DataClassName('NoteTagRow')
class NoteTags extends Table {
  TextColumn get noteId =>
      text().references(Notes, #id, onDelete: KeyAction.cascade)();

  TextColumn get tagId =>
      text().references(Tags, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column<Object>> get primaryKey => {noteId, tagId};
}

@DataClassName('AttachmentRow')
class Attachments extends Table {
  TextColumn get id => text()();

  TextColumn get noteId => text()();

  TextColumn get description => text().nullable()();

  TextColumn get mimeType => text()();

  BlobColumn get bytes => blob()();

  IntColumn get byteLength => integer()();

  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('ChunkRow')
class Chunks extends Table {
  TextColumn get id => text()();

  TextColumn get noteId => text()();

  IntColumn get chunkIndex => integer()();

  TextColumn get content => text()();

  IntColumn get startOffset => integer()();

  IntColumn get endOffset => integer()();

  TextColumn get contentHash => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('EmbeddingRow')
class EmbeddingCache extends Table {
  TextColumn get contentHash => text()();

  TextColumn get providerId => text()();

  IntColumn get dimensions => integer()();

  BlobColumn get vector => blob()();

  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {contentHash, providerId};
}
