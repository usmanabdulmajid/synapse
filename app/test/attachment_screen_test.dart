library;

import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/failure.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/data/vector_search_service.dart';
import 'package:synapse_app/domain/attachment_picker.dart';
import 'package:synapse_app/domain/attachments.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/passage_search.dart';
import 'package:synapse_app/domain/library.dart';
import 'package:synapse_app/domain/repositories.dart';
import 'package:synapse_app/presentation/notebook/note_attachments.dart';

import 'support/image_bytes.dart';
import 'support/test_harness.dart';

class FakeImagePicker implements ImagePicker {
  FakeImagePicker(this.result);

  ImagePickResult result;

  int calls = 0;

  @override
  Future<ImagePickResult> pickImageBytes() async {
    calls++;
    return result;
  }
}

class _UnreadableAttachmentsRepository implements NoteRepository {
  _UnreadableAttachmentsRepository(this._real);

  final NoteRepository _real;

  @override
  Future<Result<NoteAttachments>> attachmentsOn(String noteId) async =>
      const Err(StorageFailure('attachments unavailable'));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<Result<List<Note>>> listNotes() => _real.listNotes();

  @override
  Future<Result<Note>> getNote(String id) => _real.getNote(id);

  @override
  Future<Result<Note>> saveNote(Note note) => _real.saveNote(note);

  @override
  Future<Result<void>> deleteNote(String id) => _real.deleteNote(id);

  @override
  Future<Result<List<RetrievedPassage>>> searchKeyword(
    String query, {
    int limit = 20,
  }) => _real.searchKeyword(query, limit: limit);

  @override
  Future<Result<List<Chunk>>> pendingChunks({int limit = 64}) =>
      _real.pendingChunks(limit: limit);

  @override
  Future<Result<void>> storeEmbeddings(Map<String, Float32List> byChunkId) =>
      _real.storeEmbeddings(byChunkId);

  @override
  Future<Result<List<Chunk>>> embeddedChunks() => _real.embeddedChunks();

  @override
  Future<Result<int>> markStaleEmbeddings(String currentProviderId) =>
      _real.markStaleEmbeddings(currentProviderId);

  @override
  Future<Result<Chunk>> getChunk(String chunkId) => _real.getChunk(chunkId);

  @override
  Future<Result<List<Notebook>>> listNotebooks() => _real.listNotebooks();

  @override
  Future<Result<String>> saveNotebook({String? id, required String name}) =>
      _real.saveNotebook(id: id, name: name);

  @override
  Future<Result<int>> deleteNotebook(String id) => _real.deleteNotebook(id);

  @override
  Future<Result<List<Tag>>> tagsOn(String noteId) => _real.tagsOn(noteId);

  @override
  Future<Result<List<Tag>>> listTags() => _real.listTags();

  @override
  Future<Result<void>> setTagsOn(String noteId, Iterable<String> names) =>
      _real.setTagsOn(noteId, names);

  @override
  Future<Result<void>> setNotebookOn(String noteId, String? notebookId) =>
      _real.setNotebookOn(noteId, notebookId);

  @override
  Future<Result<Set<String>>> noteIdsForScope(SearchScope scope) =>
      _real.noteIdsForScope(scope);

  @override
  Future<Result<String>> attachImage({
    required String noteId,
    required ImagePickResult picked,
    String? description,
  }) => _real.attachImage(
    noteId: noteId,
    picked: picked,
    description: description,
  );

  @override
  Future<Result<void>> removeAttachment(String attachmentId) =>
      _real.removeAttachment(attachmentId);
}

Future<void> pumpEditor(
  WidgetTester tester,
  AppDatabase database, {
  required String noteId,
  String title = '',
  String body = 'A note with an attachment.',
  required ImagePicker picker,
  NoteRepository? repository,
}) async {
  final container = createTestContainer(database);
  await repositoryOf(container).saveNote(
    Note(
      id: noteId,
      title: title,
      body: body,
      updatedAt: DateTime(2026, 10, 3, 12),
      createdAt: DateTime(2026, 10, 3, 12),
    ),
  );

  await pumpApp(
    tester,
    database,
    initialLocation: '/notes/$noteId',
    repository: repository,
    imagePicker: picker,
  );
}

Future<void> attachThroughTheScreen(
  WidgetTester tester, {
  String description = '',
}) async {
  if (description.isNotEmpty) {
    await tester.enterText(
      find.widgetWithText(TextField, 'Image description'),
      description,
    );
  }
  final button = find.text('Add image');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

Finder get theImage => find.byType(AttachmentThumbnail);

void main() {
  testWidgets('an image attached through the screen is shown on the note', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final picker = FakeImagePicker(ImagePickResult.picked(tinyPng()));

    await pumpEditor(
      tester,
      database,
      noteId: 'kettle',
      title: 'The kettle',
      picker: picker,
    );
    expect(theImage, findsNothing, reason: 'nothing is attached yet');
    expect(find.text('No images on this note yet.'), findsOneWidget);

    await attachThroughTheScreen(tester, description: 'A red square');

    expect(picker.calls, 1, reason: 'the port is what the screen goes through');
    expect(theImage, findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('an attachment that cannot be decoded states it on the note', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    final picker = FakeImagePicker(ImagePickResult.picked(notAnImage()));

    await pumpEditor(tester, database, noteId: 'n', picker: picker);
    await attachThroughTheScreen(tester);

    expect(
      find.textContaining('not an image this app can show'),
      findsOneWidget,
      reason: 'the failure must be visible on the note',
    );

    expect(find.text('A note with an attachment.'), findsOneWidget);
    expect(await database.attachmentCount(), 0);
  });

  testWidgets(
    'an unreadable attachment row is stated, and the note still reads',
    (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      final real = repositoryOf(container);
      await real.saveNote(
        Note(
          id: 'n',
          title: 'A note',
          body: 'The body is still here.',
          updatedAt: DateTime(2026, 10, 3),
          createdAt: DateTime(2026, 10, 3),
        ),
      );

      await database.insertAttachment(
        AttachmentsCompanion.insert(
          id: 'corrupt',
          noteId: 'n',
          description: const Value('Backup image'),
          mimeType: 'image/png',
          bytes: notAnImage(),
          byteLength: notAnImage().length,
          createdAt: 1000,
        ),
      );

      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/n',
        imagePicker: FakeImagePicker(ImagePickResult.cancelled()),
      );

      expect(
        find.textContaining('could not be read'),
        findsOneWidget,
        reason: 'the unreadable row is described on the note',
      );
      expect(
        find.text('The body is still here.'),
        findsOneWidget,
        reason: 'the note is not emptied by an unreadable attachment',
      );
    },
  );

  testWidgets('a storage failure for attachments is reachable and stated', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final container = createTestContainer(database);

    await repositoryOf(container).saveNote(
      Note(
        id: 'n',
        title: 'A note',
        body: 'A note with an attachment.',
        updatedAt: DateTime(2026, 10, 3),
        createdAt: DateTime(2026, 10, 3),
      ),
    );
    final failing = _UnreadableAttachmentsRepository(repositoryOf(container));

    await pumpApp(
      tester,
      database,
      initialLocation: '/notes/n',
      repository: failing,
      imagePicker: FakeImagePicker(ImagePickResult.cancelled()),
    );

    await tester.pump(const Duration(milliseconds: 50));

    expect(
      find.textContaining('images could not be read'),
      findsOneWidget,
      reason:
          'the error state must be reachable: decided from hasError, because '
          'Riverpod reports a failed build as a loading state',
    );
  });

  group('the name an image is announced as', () {
    testWidgets('a described image is announced by its description', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpEditor(
        tester,
        database,
        noteId: 'n',
        title: 'The kettle',
        picker: FakeImagePicker(ImagePickResult.picked(tinyPng())),
      );
      await attachThroughTheScreen(tester, description: 'A red square');

      final label = tester
          .getSemantics(
            find.descendant(of: theImage, matching: find.byType(Image)),
          )
          .getSemanticsData()
          .label
          .trim();
      expect(label, 'A red square');

      handle.dispose();
    });

    testWidgets('an image with no description is announced with its note', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpEditor(
        tester,
        database,
        noteId: 'n',
        title: 'The kettle',
        picker: FakeImagePicker(ImagePickResult.picked(tinyPng())),
      );

      await attachThroughTheScreen(tester);

      final label = tester
          .getSemantics(
            find.descendant(of: theImage, matching: find.byType(Image)),
          )
          .getSemanticsData()
          .label
          .trim();
      expect(
        label,
        'Image on “The kettle”',
        reason:
            'an undescribed image is announced with its note rather than as an '
            'unlabelled graphic',
      );
      expect(label, isNotEmpty);

      handle.dispose();
    });

    testWidgets('the announced name never falls back to nothing', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpEditor(
        tester,
        database,
        noteId: 'n',
        picker: FakeImagePicker(ImagePickResult.picked(tinyPng())),
      );
      await attachThroughTheScreen(tester);

      final label = tester
          .getSemantics(
            find.descendant(of: theImage, matching: find.byType(Image)),
          )
          .getSemanticsData()
          .label
          .trim();
      expect(label, isNotEmpty);
      expect(label, 'Image attached to this note');

      handle.dispose();
    });
  });

  testWidgets('the note still searches by its own text with an image on it', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpEditor(
      tester,
      database,
      noteId: 'espresso',
      title: 'The espresso machine',
      body: 'I should buy descaler for the espresso machine.',
      picker: FakeImagePicker(ImagePickResult.picked(tinyPng())),
    );
    await attachThroughTheScreen(tester, description: 'The machine');
    expect(theImage, findsOneWidget);

    final container = createTestContainer(database);
    final search = PassageSearch(
      repository: repositoryOf(container),
      vectorSearch: VectorSearchService(
        database: database,
        providerId: LocalHashEmbeddingProvider().providerId,
      ),
      embedder: LocalHashEmbeddingProvider(),
    );

    final passages = await search('descaler');

    expect(
      passages.map((passage) => passage.noteId),
      contains('espresso'),
      reason: 'the attachment must not remove the note from the keyword index',
    );
  });

  testWidgets('a cancelled pick says nothing and stores nothing', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpEditor(
      tester,
      database,
      noteId: 'n',
      picker: FakeImagePicker(ImagePickResult.cancelled()),
    );
    await attachThroughTheScreen(tester);

    expect(theImage, findsNothing);

    expect(
      find.byKey(attachmentFailureNotice),
      findsNothing,
      reason: 'the user changing their mind is not a failure to report',
    );
    expect(await database.attachmentCount(), 0);
  });
}
