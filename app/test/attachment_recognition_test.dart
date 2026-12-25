library;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/content_hash.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/domain/attachment_picker.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/repositories.dart';
import 'package:synapse_app/domain/text_extraction.dart';

import 'support/image_bytes.dart';
import 'support/test_harness.dart';

const String recognisedParagraph =
    'The thermostat was replaced during the March service visit.';

const String onlyInTheImage = 'thermostat';

const String bodyText = 'The kettle is on the counter by the window.';

Note theNote({String id = 'n'}) => Note(
  id: id,
  title: 'A note',
  body: bodyText,
  updatedAt: DateTime(2026, 10, 3, 12),
  createdAt: DateTime(2026, 10, 3, 12),
);

class _SlowExtractor implements TextExtractor {
  final Completer<void> _gate = Completer<void>();

  int calls = 0;

  @override
  String get recogniserId => 'slow-test-recogniser';

  @override
  bool get isAvailable => true;

  void answer() => _gate.complete();

  @override
  Future<Result<ImageText>> extract(Uint8List bytes) async {
    calls++;
    await _gate.future;

    return Ok(
      ImageText(
        text: recognisedParagraph,
        passages: <RecognisedPassage>[
          RecognisedPassage(
            text: recognisedParagraph,
            start: 0,
            end: recognisedParagraph.length,
          ),
        ],
      ),
    );
  }
}

Future<List<AttachmentRow>> waitForReadInFlight(
  AppDatabase database,
  String noteId,
  int Function() callsMade,
) async {
  for (var attempt = 0; attempt < 200; attempt++) {
    final rows = await database.attachmentsFor(noteId);
    if (rows.isNotEmpty && callsMade() > 0) return rows;
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  fail('recognition never started, so nothing was in flight to cancel');
}

Future<bool> finds(NoteRepository repository, String term) async {
  final result = await repository.searchKeyword(term);
  return (result.valueOrNull ?? const <RetrievedPassage>[]).isNotEmpty;
}

void main() {
  late AppDatabase database;
  late _SlowExtractor extractor;
  late DriftNoteRepository repository;

  setUp(() {
    database = createTestDatabase();
    extractor = _SlowExtractor();
    repository = DriftNoteRepository(
      database: database,
      embeddingProviderId: LocalHashEmbeddingProvider().providerId,
      textExtractor: extractor,
    );
  });

  tearDown(() => database.close());

  group('deleting the attachment while it is being read', () {
    test('cancels the work: nothing is written for a row that is gone', () async {
      await repository.saveNote(theNote());
      final attaching = repository.attachImage(
        noteId: 'n',
        picked: PickedImage(tinyPng()),
      );

      final rows = await waitForReadInFlight(
        database,
        'n',
        () => extractor.calls,
      );
      final attachmentId = rows.single.id;
      expect(
        extractor.calls,
        1,
        reason: 'the recognition has to be running for this to be mid-flight',
      );

      final removed = await repository.removeAttachment(attachmentId);
      expect(removed.isOk, isTrue);
      expect(await database.attachmentsFor('n'), isEmpty);

      extractor.answer();
      final stored = await attaching;

      expect(
        stored.isOk,
        isTrue,
        reason:
            'the call reports what it stored; the reader\'s delete is not an '
            'error it should be told about',
      );
      expect(
        await database.attachmentChunkCount(attachmentId),
        0,
        reason:
            'passages addressed to a deleted attachment would be findable and '
            'unopenable at once — the failure cancellation exists to prevent',
      );
      expect(
        await finds(repository, onlyInTheImage),
        isFalse,
        reason: 'nothing from the deleted image reaches the search index',
      );
      expect(
        await finds(repository, 'kettle'),
        isTrue,
        reason: 'and the note keeps its own text throughout',
      );
    });

    test('the same recogniser, with no delete, does get indexed', () async {
      await repository.saveNote(theNote());
      final attaching = repository.attachImage(
        noteId: 'n',
        picked: PickedImage(tinyPng()),
      );

      await waitForReadInFlight(database, 'n', () => extractor.calls);
      extractor.answer();
      final stored = await attaching;

      expect(stored.isOk, isTrue);
      expect(
        await finds(repository, onlyInTheImage),
        isTrue,
        reason:
            'the slow recogniser\'s answer does reach the index when the '
            'attachment is still there',
      );
    });
  });

  group('a passage is written only while its attachment exists', () {
    late DriftNoteRepository quick;

    setUp(() {
      quick = DriftNoteRepository(
        database: database,
        embeddingProviderId: LocalHashEmbeddingProvider().providerId,
      );
    });

    ChunksCompanion passageFor(String attachmentId, String text) =>
        ChunksCompanion.insert(
          id: AppDatabase.attachmentChunkId('n', attachmentId, 0),
          noteId: 'n',
          chunkIndex: 0,
          content: text,
          startOffset: 0,
          endOffset: text.length,
          contentHash: contentHash(text),
        );

    test('a write against a deleted attachment leaves no row', () async {
      await quick.saveNote(theNote());
      final attached = await quick.attachImage(
        noteId: 'n',
        picked: PickedImage(pngWithText(recognisedParagraph)),
      );
      final attachmentId = attached.valueOrNull!.id;
      await quick.removeAttachment(attachmentId);

      final written = await database.storeAttachmentChunksIfLive(
        'n',
        attachmentId,
        [passageFor(attachmentId, recognisedParagraph)],
      );

      expect(
        written,
        isFalse,
        reason: 'the row is the authority: a gone attachment gets no passages',
      );
      expect(
        await database.attachmentChunkCount(attachmentId),
        0,
        reason:
            'rows addressed to a deleted attachment are unreachable by the '
            'cascade that would have removed them, so none may exist',
      );
      expect(
        await finds(quick, onlyInTheImage),
        isFalse,
        reason: 'and nothing from it reaches the search index',
      );
    });

    test('a write against a live attachment is stored as usual', () async {
      await quick.saveNote(theNote());
      final attached = await quick.attachImage(
        noteId: 'n',
        picked: PickedImage(tinyPng()),
      );
      final attachmentId = attached.valueOrNull!.id;
      expect(
        await database.attachmentChunkCount(attachmentId),
        0,
        reason: 'a blank image contributes no passages of its own',
      );

      final written = await database.storeAttachmentChunksIfLive(
        'n',
        attachmentId,
        [passageFor(attachmentId, recognisedParagraph)],
      );

      expect(written, isTrue);
      expect(await database.attachmentChunkCount(attachmentId), 1);
      expect(
        await finds(quick, onlyInTheImage),
        isTrue,
        reason: 'the same write does land when the attachment is still there',
      );
    });
  });

  group('deleting an attachment that was already recognised', () {
    test('takes its passages out of the index with it', () async {
      await repository.saveNote(theNote());

      final quick = DriftNoteRepository(
        database: database,
        embeddingProviderId: LocalHashEmbeddingProvider().providerId,
      );
      final attached = await quick.attachImage(
        noteId: 'n',
        picked: PickedImage(pngWithText(recognisedParagraph)),
      );
      final attachmentId = attached.valueOrNull!.id;
      expect(
        await finds(quick, onlyInTheImage),
        isTrue,
        reason:
            'the passages are indexed before the delete, or the test proves '
            'nothing about removing them',
      );

      await quick.removeAttachment(attachmentId);

      expect(await database.attachmentChunkCount(attachmentId), 0);
      expect(
        await finds(quick, onlyInTheImage),
        isFalse,
        reason:
            'a removed image must not stay findable by the words inside it: its '
            'citation would open an attachment that is not there',
      );
      expect(
        await finds(quick, 'kettle'),
        isTrue,
        reason: 'the note is untouched by removing one of its images',
      );
    });
  });
}
