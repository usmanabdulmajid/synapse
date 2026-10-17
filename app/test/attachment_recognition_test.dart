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
import 'package:synapse_app/presentation/notebook/note_attachments.dart';

import 'note_editor_toolbar_test.dart' show focusAndRaiseKeyboard, toolbarKey;
import 'support/fake_image_picker.dart';
import 'support/image_bytes.dart';
import 'support/test_harness.dart';

Future<void> attachThroughToolbar(WidgetTester tester) async {
  addTearDown(tester.view.reset);
  await focusAndRaiseKeyboard(tester);
  final key = toolbarKey('Image');
  await tester.ensureVisible(key);
  await tester.tap(key);
  await tester.pump();
}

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
      final attachmentId = attached.valueOrNull!;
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
      final attachmentId = attached.valueOrNull!;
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
      final attachmentId = attached.valueOrNull!;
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

  group('progress', () {
    testWidgets('a read in flight is announced, and stops when it finishes', (
      tester,
    ) async {
      final noteDatabase = createTestDatabase();
      addTearDown(noteDatabase.close);
      final slow = _SlowExtractor();
      final container = createTestContainer(noteDatabase);
      await repositoryOf(container).saveNote(theNote());

      final handle = tester.ensureSemantics();
      await pumpApp(
        tester,
        noteDatabase,
        initialLocation: '/notes/n',
        imagePicker: FakeImagePicker(ImagePickResult.picked(tinyPng())),
        textExtractor: slow,
      );

      expect(
        find.byType(RecognitionProgress),
        findsNothing,
        reason: 'nothing has been attached yet',
      );

      expect(find.text('Add image'), findsNothing);

      await attachThroughToolbar(tester);
      await tester.pump();

      expect(
        find.byType(RecognitionProgress),
        findsOneWidget,
        reason: 'the wait is real and is stated rather than left as silence',
      );
      final announced = tester
          .getSemantics(find.byType(RecognitionProgress))
          .getSemanticsData();
      expect(
        announced.flagsCollection.isLiveRegion,
        isTrue,
        reason: 'the line arrives during a state, so it has to be announced',
      );
      expect(announced.label, contains('Reading text from the image'));

      slow.answer();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        find.byType(RecognitionProgress),
        findsNothing,
        reason: 'a line that stays up after the work is a lie about the device',
      );
      handle.dispose();
    });

    testWidgets('the image being read can be removed, and that cancels it', (
      tester,
    ) async {
      final noteDatabase = createTestDatabase();
      addTearDown(noteDatabase.close);
      final slow = _SlowExtractor();
      final container = createTestContainer(noteDatabase);
      await repositoryOf(container).saveNote(theNote());

      final existing = await repositoryOf(container).attachImage(
        noteId: 'n',
        picked: PickedImage(pngWithText('A first image, already read.')),
      );
      expect(existing.isOk, isTrue);

      await pumpApp(
        tester,
        noteDatabase,
        initialLocation: '/notes/n',
        imagePicker: FakeImagePicker(ImagePickResult.picked(tinyPng())),
        textExtractor: slow,
      );
      expect(
        find.byType(AttachmentThumbnail),
        findsOneWidget,
        reason: 'the image already on the note is listed',
      );

      await attachThroughToolbar(tester);
      await tester.pump();
      expect(
        find.byType(RecognitionProgress),
        findsOneWidget,
        reason: 'the read is running',
      );

      final firstRemove = find.textContaining('Remove image');
      await tester.ensureVisible(firstRemove);
      await tester.tap(firstRemove);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final rows = await noteDatabase.attachmentsFor('n');
      expect(rows, hasLength(1), reason: 'the listed image went, no more');
      expect(rows.single.id, isNot(existing.valueOrNull));
      expect(
        find.byType(AttachmentThumbnail),
        findsOneWidget,
        reason:
            'the removed image is off the note, and the other is still on it',
      );
      expect(
        find.byType(RecognitionProgress),
        findsOneWidget,
        reason: 'and removing it did not stop the read of the other one',
      );

      final removeWhileReading = find.textContaining('Remove image');
      await tester.ensureVisible(removeWhileReading);
      await tester.tap(removeWhileReading);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(await noteDatabase.attachmentsFor('n'), isEmpty);

      slow.answer();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        await finds(repositoryOf(container), onlyInTheImage),
        isFalse,
        reason:
            'the cancelled read wrote nothing: the word only that image held '
            'is not in the index',
      );
      expect(find.byType(RecognitionProgress), findsNothing);

      expect(find.textContaining('No images'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(NoteAttachmentsRegion),
          matching: find.byType(AttachmentThumbnail),
        ),
        findsNothing,
      );
    });
  });
}
