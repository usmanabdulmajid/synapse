library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/data/text_recognition_web.dart';
import 'package:synapse_app/domain/attachment_picker.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/injection.dart';

import 'support/image_bytes.dart';
import 'support/test_harness.dart';

Note theNote({String id = 'n'}) => Note(
  id: id,
  title: 'A note',
  body: 'The kettle is on the counter.',
  updatedAt: DateTime(2026, 10, 3, 12),
  createdAt: DateTime(2026, 10, 3, 12),
);

void main() {
  group('the web binding reads nothing, and says so', () {
    test('it reports itself unavailable, before anything is attached', () {
      const extractor = AbsentTextExtractor();
      expect(extractor.isAvailable, isFalse);
      expect(
        extractor.recogniserId,
        isNotEmpty,
        reason:
            'a recogniser still names itself, so a log can say which failed',
      );
    });

    test('extraction is a success with no passages, not a failure', () async {
      const extractor = AbsentTextExtractor();
      final result = await extractor.extract(notAnImage());
      expect(result.isOk, isTrue);
      expect(result.valueOrNull!.passages, isEmpty);
      expect(result.valueOrNull!.isEmpty, isTrue);
    });

    test('the availability the inline image reads comes from the bound recogniser', () {
      final webDatabase = createTestDatabase();
      addTearDown(webDatabase.close);
      final web = createTestContainer(
        webDatabase,
        textExtractor: const AbsentTextExtractor(),
      );
      expect(web.read(imageTextRecognitionAvailableProvider), isFalse);

      final hostDatabase = createTestDatabase();
      addTearDown(hostDatabase.close);
      final host = createTestContainer(hostDatabase);
      expect(
        host.read(imageTextRecognitionAvailableProvider),
        isTrue,
        reason:
            'the app\'s own binding on a host is the substitute recogniser, so '
            'a host build must not tell its reader that reading is phone-only',
      );
    });
  });

  group('attaching on the web is not an error', () {
    test(
      'the image is stored, nothing is indexed, and no failure is reported',
      () async {
        final database = createTestDatabase();
        addTearDown(database.close);
        final repository = DriftNoteRepository(
          database: database,
          embeddingProviderId: LocalHashEmbeddingProvider().providerId,
          textExtractor: const AbsentTextExtractor(),
        );
        await repository.saveNote(theNote());

        final attached = await repository.attachImage(
          noteId: 'n',
          picked: PickedImage(
            pngWithText('A page of text nobody can read here.'),
          ),
        );

        expect(attached.isOk, isTrue);
        final attachmentId = attached.valueOrNull!.id;
        expect(
          (await repository.attachmentsOn('n')).valueOrNull!.summary.showable,
          1,
          reason:
              'the image is attached and shown on the web like anywhere else',
        );
        expect(
          await database.attachmentChunkCount(attachmentId),
          0,
          reason: 'and it contributes no searchable text, which is the limit',
        );
        expect(
          (await repository.recognisedTextOn('n', attachmentId)).valueOrNull,
          isEmpty,
        );

        expect(attached.failureOrNull, isNull);
      },
    );
  });
}
