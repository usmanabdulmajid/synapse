library;

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/failure.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/domain/attachment_picker.dart';
import 'package:synapse_app/domain/attachments.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/text_extraction.dart';
import 'package:synapse_app/injection.dart';

import 'support/image_bytes.dart';
import 'support/test_harness.dart';

const String attachmentPreamble =
    'Service log, page four. Boiler room, Tuesday.';

const String attachmentLog =
    'The pressure was set to 1.2 bar at the last annual service, and the '
    'expansion vessel was recharged.';

const String attachmentText = '$attachmentPreamble\n\n$attachmentLog';

final String attachmentTextInImage = imageTextIn(pngWithText(attachmentText));

const String bodyText =
    'Keys are on the hook by the door. The spare set lives with next door.';

Note theNote({String id = 'boiler'}) => Note(
  id: id,
  title: 'Boiler',
  body: bodyText,
  updatedAt: DateTime(2026, 10, 3, 12),
  createdAt: DateTime(2026, 10, 3, 12),
);

class _RefusingExtractor implements TextExtractor {
  const _RefusingExtractor();

  @override
  String get recogniserId => 'refusing-test-recogniser';

  @override
  bool get isAvailable => true;

  @override
  Future<Result<ImageText>> extract(Uint8List bytes) async =>
      const Err(TextRecognitionFailure('the test recogniser refused this one'));
}

void main() {
  late AppDatabase database;
  late ProviderContainer container;

  setUp(() {
    database = createTestDatabase();
    container = createTestContainer(database);
  });

  tearDown(() => container.dispose());

  Future<Result<StoredAttachment>> attach(Uint8List bytes) async {
    await repositoryOf(container).saveNote(theNote());
    return repositoryOf(container)
        .attachImage(noteId: theNote().id, picked: PickedImage(bytes));
  }

  Future<List<RetrievedPassage>> search(String query) async {
    final result = await repositoryOf(container).searchKeyword(query);
    return result.valueOrNull ?? const <RetrievedPassage>[];
  }

  group('criterion one — recognised text is findable, and names its attachment', () {
    test('a word that appears only in the attachment is found', () async {
      final attached = await attach(pngWithText(attachmentText));
      final attachmentId = attached.valueOrNull?.id;
      expect(attachmentId, isNotNull, reason: 'the image must be stored first');

      final passages = await search('expansion vessel');

      expect(
        passages,
        isNotEmpty,
        reason:
            'text recognised in an attachment must join the note\'s own text '
            'in the searchable index',
      );
      expect(
        passages.first.text,
        contains('expansion vessel'),
        reason: 'the passage must be the recognised text, not the note body',
      );
      expect(
        passages.first.attachmentId,
        attachmentId,
        reason:
            'a result drawn from an attachment must identify the attachment it '
            'came from, so a citation can point at it',
      );
    });

    test('the note is still found by its own text', () async {
      await attach(pngWithText(attachmentText));

      final passages = await search('spare set');
      expect(passages, isNotEmpty);
      expect(
        passages.first.attachmentId,
        isNull,
        reason: 'a passage from the note body comes from no attachment',
      );
    });
  });

  group('criterion two — offsets point inside the attachment', () {
    test('the offsets cut the passage out of the attachment\'s own bytes', () async {
      final attached = await attach(pngWithText(attachmentText));
      final attachmentId = attached.valueOrNull!.id;

      final passages = await search('expansion vessel');
      expect(passages, isNotEmpty);
      final passage = passages.first;

      final found = await repositoryOf(container).attachmentsOn(theNote().id);
      final stored = found.valueOrNull!.showable.single;
      expect(stored.id, attachmentId);
      expect(stored.bytes, hasLength(pngWithText(attachmentText).length));

      final recognisedInImage = imageTextIn(stored.bytes);
      expect(
        recognisedInImage,
        attachmentTextInImage,
        reason: 'the stored image is the one that was attached',
      );
      expect(
        passage.start,
        greaterThan(0),
        reason:
            'the cited passage sits after the attachment\'s preamble, so its '
            'start offset is not zero — which is what makes a discarded offset '
            'detectable',
      );
      expect(
        passage.end,
        lessThanOrEqualTo(recognisedInImage.length),
        reason: 'the offsets must be inside the attachment, not past its end',
      );
      expect(
        passage.end,
        greaterThan(attachmentPreamble.length),
        reason: 'the passage begins after the preamble, in attachment space',
      );
      expect(
        recognisedInImage.substring(passage.start, passage.end),
        passage.text,
        reason:
            'cutting the attachment with the passage offsets must produce the '
            'passage — which is what makes a citation open the right thing',
      );

      expect(
        passage.end,
        greaterThan(bodyText.length),
        reason:
            'the offsets are attachment coordinates; in body coordinates they '
            'would be past the end of the note',
      );
    });

    test(
      'the passage can be opened: its attachment is readable by id',
      () async {
        final attached = await attach(pngWithText(attachmentText));
        final attachmentId = attached.valueOrNull!.id;

        final passages = await search('expansion vessel');
        final passage = passages.first;

        final found = await repositoryOf(container).attachmentsOn(theNote().id);
        final opened = found.valueOrNull!.showable.firstWhere(
          (attachment) => attachment.id == passage.attachmentId,
        );
        expect(opened.id, attachmentId);
        expect(
          opened.mimeType,
          'image/png',
          reason: 'what the citation opens has to be the stored attachment',
        );
      },
    );
  });

  group('the recognised passages are readable, with their own offsets', () {
    test('they come back attributed, with attachment coordinates', () async {
      final attached = await attach(pngWithText(attachmentText));
      final attachmentId = attached.valueOrNull!.id;

      final result = await repositoryOf(container)
          .recognisedTextOn(theNote().id, attachmentId);
      final found = result.valueOrNull;

      expect(found, isNotNull);
      expect(found, isNotEmpty);
      for (final passage in found!) {
        expect(passage.attachmentId, attachmentId);
        expect(
          attachmentTextInImage.substring(passage.start, passage.end),
          passage.text,
          reason: 'each passage addresses the attachment it was read from',
        );
      }
      expect(
        found.map((passage) => passage.text),
        contains(attachmentLog),
        reason: 'the paragraph the image holds is one of the passages',
      );
      expect(
        found.any((passage) => passage.start > 0),
        isTrue,
        reason:
            'at least one passage sits after the preamble, so the offsets are '
            'not all zero',
      );
    });

    test(
      'an attachment that was removed reads as nothing, not as a failure',
      () async {
        final result = await repositoryOf(container)
            .recognisedTextOn(theNote().id, 'no-such-attachment');
        expect(result.isOk, isTrue);
        expect(result.valueOrNull, isEmpty);
      },
    );
  });

  group('criterion four — no text is not an error', () {
    test(
      'a blank attachment is stored, indexed as nothing, and no failure',
      () async {
        final attached = await attach(tinyPng());

        expect(
          attached.isOk,
          isTrue,
          reason: 'a blank page is not a fault, so nothing is reported as one',
        );

        final found = await repositoryOf(container).attachmentsOn(theNote().id);
        expect(
          found.valueOrNull!.summary.showable,
          1,
          reason: 'the image is still attached and still showable',
        );

        final onTheBody = await search('hook');
        expect(
          onTheBody.every((passage) => passage.attachmentId == null),
          isTrue,
          reason: 'a blank attachment contributes no passages',
        );
        expect(
          await database.attachmentChunkCount(attached.valueOrNull!.id),
          0,
          reason: 'a blank attachment is simply not indexed',
        );
      },
    );

    test('the recogniser reports an image with no text as a success', () async {
      final extracted = await container
          .read(textExtractorProvider)
          .extract(tinyPng());

      expect(extracted.isOk, isTrue);
      expect(extracted.valueOrNull!.passages, isEmpty);
    });
  });

  group('criterion five — a failure is a value, and the note stays searchable', () {
    test('an unreadable image is refused before storage, as a value', () async {
      final attached = await attach(notAnImage());

      expect(attached.isErr, isTrue);
      expect(
        attached.failureOrNull,
        isA<UnreadableAttachmentFailure>(),
        reason: 'a file that is not an image is refused by the format check',
      );
    });

    test(
      'a recogniser that fails reports a value, and the body still searches',
      () async {
        await repositoryOf(container).saveNote(theNote());
        final refusing = DriftNoteRepository(
          database: database,
          embeddingProviderId: LocalHashEmbeddingProvider().providerId,
          textExtractor: const _RefusingExtractor(),
        );

        final attached = await refusing.attachImage(
          noteId: theNote().id,
          picked: ImagePickResult.picked(tinyPng()),
        );

        expect(
          attached.isOk,
          isTrue,
          reason: 'a recognition failure must not undo the stored image',
        );
        final stored = attached.valueOrNull!;
        final failure = stored.recognitionFailure;
        expect(
          failure,
          isA<TextRecognitionFailure>(),
          reason:
              'a recogniser failure travels out of the port as a value, naming '
              'the recogniser that failed',
        );
        expect(
          (failure! as TextRecognitionFailure).detail,
          isNotEmpty,
          reason: 'the failure must be renderable',
        );
        final images = await refusing.attachmentsOn(theNote().id);
        expect(
          images.valueOrNull?.showable.map((image) => image.id),
          contains(stored.id),
          reason: 'the stored image must remain reachable in the note',
        );

        final passages = await search('spare set');
        expect(
          passages,
          isNotEmpty,
          reason: 'the note remains searchable by its own text',
        );
        expect(passages.first.attachmentId, isNull);
      },
    );
  });

  group('the port is the seam, and it bites', () {
    test('the substitute recogniser is what runs by default', () async {
      final extractor = container.read(textExtractorProvider);
      final extracted = await extractor.extract(pngWithText(attachmentText));
      expect(
        extracted.valueOrNull?.text,
        attachmentText,
        reason:
            'a test can reach extraction through the port without a device; '
            'this is the substitute bound in injection.dart',
      );
    });

    test(
      'the default recogniser reports no text for an image with none',
      () async {
        final extractor = container.read(textExtractorProvider);
        final extracted = await extractor.extract(tinyPng());
        expect(extracted.isOk, isTrue);
        expect(extracted.valueOrNull!.passages, isEmpty);
      },
    );

    test(
      'an editing save never deletes what an attachment contributed',
      () async {
        await attach(pngWithText(attachmentText));
        expect(await search('expansion vessel'), isNotEmpty);

        await repositoryOf(container)
            .saveNote(theNote().copyWith(body: '$bodyText Edited since.'));

        expect(
          await search('expansion vessel'),
          isNotEmpty,
          reason: 'editing the note must not un-index its attachments',
        );
        expect(await search('Edited since'), isNotEmpty);
      },
    );
  });
}

extension on Note {
  Note copyWith({String? body}) => Note(
    id: id,
    title: title,
    body: body ?? this.body,
    updatedAt: updatedAt.add(const Duration(minutes: 1)),
    createdAt: createdAt,
  );
}
