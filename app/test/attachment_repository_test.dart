library;

import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/failure.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/domain/attachment_picker.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_core/synapse_core.dart';

import 'support/image_bytes.dart';
import 'support/test_harness.dart';

Note noteWith(String id, String body) => Note(
  id: id,
  title: 'Note $id',
  body: body,
  updatedAt: DateTime(2026, 10, 3, 12),
  createdAt: DateTime(2026, 10, 3, 12),
);

void main() {
  late AppDatabase database;
  late DriftNoteRepository repository;

  setUp(() {
    database = createTestDatabase();
    repository = DriftNoteRepository(
      database: database,
      embeddingProviderId: LocalHashEmbeddingProvider().providerId,
    );
  });

  tearDown(() => database.close());

  Future<String> attach(
    String noteId,
    Uint8List bytes, {
    String? description,
  }) async {
    final result = await repository.attachImage(
      noteId: noteId,
      picked: PickedImage(bytes),
      description: description,
    );
    expect(result.isOk, isTrue, reason: 'the store must succeed: $result');
    return result.valueOrNull!;
  }

  group('an attachment survives a restart', () {
    test('the bytes are read back identical, from a second open', () async {
      await database.close();

      final directory = Directory.systemTemp.createTempSync('synapse-0015');
      addTearDown(() => directory.deleteSync(recursive: true));
      final file = File('${directory.path}/notebook.sqlite');
      final image = tinyPng();

      var opened = AppDatabase(NativeDatabase(file));
      var first = DriftNoteRepository(
        database: opened,
        embeddingProviderId: LocalHashEmbeddingProvider().providerId,
      );
      await first.saveNote(noteWith('kettle', 'The kettle boils.'));
      final attached = await first.attachImage(
        noteId: 'kettle',
        picked: PickedImage(image),
        description: 'A red square',
      );
      expect(attached.isOk, isTrue);
      await opened.close();

      opened = AppDatabase(NativeDatabase(file));
      addTearDown(opened.close);
      first = DriftNoteRepository(
        database: opened,
        embeddingProviderId: LocalHashEmbeddingProvider().providerId,
      );

      final attachments = (await first.attachmentsOn('kettle')).valueOrNull!;

      expect(attachments.summary.total, 1);
      expect(attachments.showable, hasLength(1));
      final stored = attachments.showable.single;
      expect(
        stored.bytes,
        image,
        reason: 'the bytes must come back byte-for-byte',
      );
      expect(stored.byteLength, image.length);
      expect(stored.mimeType, 'image/png');
      expect(stored.description, 'A red square');
      expect(stored.isDescribed, isTrue);
    });

    test(
      'a note with no attachments reads as empty, not as a failure',
      () async {
        await repository.saveNote(noteWith('plain', 'Nothing attached.'));

        final attachments = (await repository.attachmentsOn('plain'))
            .valueOrNull!;

        expect(attachments.summary.isEmpty, isTrue);
        expect(attachments.summary.unreadable, 0);
        expect(attachments.outcomes, isEmpty);
      },
    );
  });

  group('deleting a note removes its attachments and nothing else', () {
    test('the attachments go with the note', () async {
      await repository.saveNote(noteWith('doomed', 'A note that will go.'));
      await attach('doomed', tinyPng(), description: 'One');
      await attach('doomed', tinyPng(), description: 'Two');

      expect(
        (await repository.attachmentsOn('doomed')).valueOrNull!.summary.total,
        2,
      );

      await repository.deleteNote('doomed');

      expect(await database.noteById('doomed'), isNull);
      expect(await database.attachmentsFor('doomed'), isEmpty);
      expect(await database.attachmentCount(), 0);
    });

    test('no attachment is left behind as an orphan row', () async {
      await repository.saveNote(noteWith('a', 'First note.'));
      await repository.saveNote(noteWith('b', 'Second note.'));
      await attach('a', tinyPng());
      await attach('b', tinyPng());
      expect(await database.attachmentCount(), 2);

      await repository.deleteNote('a');

      expect(
        await database.attachmentCount(),
        1,
        reason:
            'exactly one row should have been removed, no more and no fewer',
      );
      expect(await database.attachmentsFor('b'), hasLength(1));
    });

    test('nothing else about the other note is touched', () async {
      const shared = 'The descaler is in the cupboard under the sink.';
      await repository.saveNote(noteWith('a', shared));
      await repository.saveNote(noteWith('b', shared));
      await attach('a', tinyPng(), description: 'On A');
      await attach('b', tinyPng(), description: 'On B');
      await repository.setTagsOn('b', ['kept']);

      final pending = (await repository.pendingChunks(limit: 100)).valueOrNull!;
      await repository.storeEmbeddings({
        for (final chunk in pending) chunk.id: Float32List.fromList([1, 1, 0]),
      });
      final embeddingsBefore = await database.anyEmbeddingCount();
      final chunksBefore = await database.chunkRowsByIds(['b#0']);
      expect(embeddingsBefore, 1, reason: 'one shared sentence, one vector');

      await repository.deleteNote('a');

      expect(
        await database.noteById('b'),
        isNotNull,
        reason: 'note b survives',
      );
      expect(
        (await repository.attachmentsOn('b')).valueOrNull!.summary.total,
        1,
        reason: 'note b keeps its own attachment',
      );
      expect(
        (await database.chunkRowsByIds(['b#0'])).length,
        chunksBefore.length,
        reason: 'note b keeps its chunks',
      );
      expect(
        await database.anyEmbeddingCount(),
        embeddingsBefore,
        reason:
            'note b keeps the vector it shares with the deleted note — the '
            'content-hash key is what makes that true',
      );
      expect((await repository.tagsOn('b')).valueOrNull!.map((t) => t.name), [
        'kept',
      ], reason: 'note b keeps its tags');
      expect(
        await database.searchKeyword('descaler', 20),
        hasLength(1),
        reason: 'note b is still findable by the text both notes shared',
      );
    });

    test('removing one attachment leaves the note and the others', () async {
      await repository.saveNote(noteWith('two', 'Two images.'));
      final first = await attach('two', tinyPng(), description: 'First');
      await attach('two', tinyPng(), description: 'Second');

      await repository.removeAttachment(first);

      final remaining = (await repository.attachmentsOn('two')).valueOrNull!;
      expect(remaining.summary.total, 1);
      expect(remaining.showable.single.description, 'Second');
      expect(await database.noteById('two'), isNotNull);
    });

    test('removing an attachment that is not there is a failure', () async {
      final result = await repository.removeAttachment('never-existed');
      expect(result.isErr, isTrue);
    });
  });

  group('an attachment that cannot be read or decoded', () {
    test('is refused at the point it is chosen, with a reason', () async {
      await repository.saveNote(noteWith('n', 'A note.'));

      final result = await repository.attachImage(
        noteId: 'n',
        picked: PickedImage(notAnImage()),
      );

      expect(result.isErr, isTrue);
      final failure = result.failureOrNull;
      expect(
        failure,
        isA<UnreadableAttachmentFailure>(),
        reason: 'a file that is not an image must be a stated failure',
      );
      expect(failure!.userMessage, contains('not an image this app can show'));

      expect(await database.attachmentCount(), 0);
    });

    test(
      'a picker that cannot read a file states it, and does not crash',
      () async {
        await repository.saveNote(noteWith('n', 'A note.'));

        final result = await repository.attachImage(
          noteId: 'n',
          picked: const FailedPick(
            'the file could not be read from the device',
          ),
        );

        expect(result.failureOrNull, isA<UnreadableAttachmentFailure>());
        expect(
          result.failureOrNull!.userMessage,
          'the file could not be read from the device',
        );
        expect(await database.attachmentCount(), 0);
      },
    );

    test(
      'a cancelled pick is a value, not an error to show the user',
      () async {
        await repository.saveNote(noteWith('n', 'A note.'));

        final result = await repository.attachImage(
          noteId: 'n',
          picked: const CancelledPick(),
        );

        expect(result.failureOrNull, isA<ImagePickCancelled>());

        expect(result.failureOrNull!.isRetryable, isTrue);
        expect(await database.attachmentCount(), 0);
      },
    );

    test(
      'bytes stored by something else are a stated failure on the note',
      () async {
        await repository.saveNote(noteWith('n', 'A note.'));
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

        final result = await repository.attachmentsOn('n');

        expect(result.isOk, isTrue);
        final attachments = result.valueOrNull!;

        expect(attachments.summary.total, 1);
        expect(attachments.summary.showable, 0);
        expect(attachments.summary.unreadable, 1);
        expect(attachments.unreadable, hasLength(1));
        expect(
          attachments.unreadable.single.reason,
          contains('could not be read'),
        );
        expect(attachments.showable, isEmpty);
      },
    );
  });

  group('the size budget for one attachment', () {
    test('a file of exactly the budget is accepted', () async {
      await repository.saveNote(noteWith('big', 'A note.'));

      final id = await attach('big', pngOfLength(maxAttachmentBytes));

      final stored = (await repository.attachmentsOn('big')).valueOrNull!;
      expect(stored.summary.total, 1);
      expect(stored.showable.single.id, id);
      expect(stored.showable.single.byteLength, maxAttachmentBytes);
    });

    test(
      'one byte over the budget is refused, and both numbers are stated',
      () async {
        await repository.saveNote(noteWith('big', 'A note.'));

        final result = await repository.attachImage(
          noteId: 'big',
          picked: PickedImage(pngOfLength(maxAttachmentBytes + 1)),
        );

        expect(result.failureOrNull, isA<AttachmentTooLargeFailure>());
        final message = result.failureOrNull!.userMessage;

        expect(message, contains('8.0 MiB'));
        expect(message, contains('over the'));
        expect(await database.attachmentCount(), 0);
      },
    );

    test('a file well under the budget is accepted', () async {
      await repository.saveNote(noteWith('small', 'A note.'));

      await attach('small', pngOfLength(1024));

      expect(await database.attachmentCount(), 1);
    });

    test('a large attachment is read back whole, into memory', () async {
      await repository.saveNote(noteWith('large', 'A note.'));
      final big = pngOfLength(6 * 1024 * 1024);
      await attach('large', big);

      final stored = (await repository.attachmentsOn('large')).valueOrNull!;

      expect(stored.showable, hasLength(1));
      final bytes = stored.showable.single.bytes;
      expect(bytes.length, big.length);
      expect(bytes.length, 6 * 1024 * 1024);

      expect(bytes, big);
    });

    test('the stored byte length is the bytes it actually stored', () async {
      await repository.saveNote(noteWith('n', 'A note.'));
      final image = tinyPng();
      await attach('n', image);

      final rows = await database.attachmentsFor('n');
      expect(rows.single.byteLength, image.length);
      expect(rows.single.bytes, image);
    });
  });

  group(
    'the note still searches by its own text while an attachment is present',
    () {
      test(
        'a keyword search finds the note after an image is attached',
        () async {
          await repository.saveNote(
            noteWith(
              'espresso',
              'I should buy descaler for the espresso machine.',
            ),
          );
          final beforeAttaching = (await repository.searchKeyword('descaler'))
              .valueOrNull!;
          expect(beforeAttaching, isNotEmpty);

          await attach('espresso', tinyPng(), description: 'The machine');

          final afterAttaching = (await repository.searchKeyword('descaler'))
              .valueOrNull!;
          expect(
            afterAttaching.map((passage) => passage.noteId),
            contains('espresso'),
            reason:
                'the attachment must not disturb the keyword index, which is what '
                'makes the note findable the moment it is saved',
          );

          expect(afterAttaching.first.chunkId, beforeAttaching.first.chunkId);
          expect(afterAttaching.first.start, beforeAttaching.first.start);
          expect(afterAttaching.first.end, beforeAttaching.first.end);
          expect(afterAttaching.first.text, beforeAttaching.first.text);
        },
      );

      test('the image bytes are not indexed as text', () async {
        await repository.saveNote(noteWith('n', 'A note about bicycles.'));
        await attach('n', tinyPng());

        final chunks = await database.chunkRowsByIds(['n#0']);
        expect(chunks, isNotEmpty);
        expect(
          chunks.every((chunk) => !chunk.content.contains('PNG')),
          isTrue,
          reason: 'image bytes must never reach the keyword index',
        );
      });
    },
  );

  group('attachments are counted honestly', () {
    test('a mix of showable and unreadable is counted as both', () async {
      await repository.saveNote(noteWith('mixed', 'A note.'));
      await attach('mixed', tinyPng(), description: 'Good one');
      await database.insertAttachment(
        AttachmentsCompanion.insert(
          id: 'corrupt',
          noteId: 'mixed',
          mimeType: 'image/png',
          bytes: notAnImage(),
          byteLength: notAnImage().length,
          createdAt: 1000,
        ),
      );

      final attachments = (await repository.attachmentsOn('mixed'))
          .valueOrNull!;

      expect(attachments.summary.total, 2);
      expect(attachments.summary.showable, 1);
      expect(attachments.summary.unreadable, 1);
      expect(attachments.showable.single.description, 'Good one');
    });

    test('the order is the order they were added', () async {
      await repository.saveNote(noteWith('ordered', 'A note.'));
      await attach('ordered', tinyPng(), description: 'First');
      await attach('ordered', tinyPng(), description: 'Second');
      await attach('ordered', tinyPng(), description: 'Third');

      final attachments = (await repository.attachmentsOn('ordered'))
          .valueOrNull!;

      expect(attachments.showable.map((a) => a.description), [
        'First',
        'Second',
        'Third',
      ]);
    });
  });
}
