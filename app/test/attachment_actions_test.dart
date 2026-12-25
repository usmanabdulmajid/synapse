library;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/failure.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/domain/attachment_picker.dart';
import 'package:synapse_app/domain/attachments.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/repositories.dart';
import 'package:synapse_app/domain/text_extraction.dart';
import 'package:synapse_app/presentation/notebook/note_attachments.dart';
import 'package:synapse_app/presentation/notebook/notes_providers.dart';

import 'support/fake_image_picker.dart';
import 'support/image_bytes.dart';
import 'support/test_harness.dart';

const String recognisedParagraph =
    'The thermostat was replaced during the March service visit.';

const String onlyInTheImage = 'thermostat';

const String bodyText = 'The kettle is on the counter by the window.';

class GatedEmbedder implements EmbeddingProvider {
  final Completer<void> gate = Completer<void>();

  final List<String> texts = <String>[];

  int callCount = 0;

  void answer() => gate.complete();

  @override
  String get providerId => 'gated-test-embedder';

  @override
  int get dimensions => 4;

  @override
  Future<Result<Float32List>> embedOne(String text) async {
    return Ok(Float32List.fromList([1, 0, 0, 0]));
  }

  @override
  Future<Result<List<Float32List>>> embed(List<String> batch) async {
    callCount++;
    texts.addAll(batch);
    await gate.future;
    return Ok([
      for (final _ in batch) Float32List.fromList([1, 0, 0, 0]),
    ]);
  }
}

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

Future<void> waitFor(
  bool Function() condition, {
  required String Function() describe,
  int attempts = 400,
}) async {
  for (var i = 0; i < attempts; i++) {
    if (condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  fail(describe());
}

void main() {
  late AppDatabase database;
  late GatedEmbedder embedder;
  late FakeImagePicker picker;
  late ProviderContainer container;

  setUp(() {
    database = createTestDatabase();
    embedder = GatedEmbedder();
    picker = FakeImagePicker(
      ImagePickResult.picked(pngWithText(recognisedParagraph)),
    );
    container = createTestContainer(
      database,
      embedder: embedder,
      imagePicker: picker,
    );
  });

  tearDown(() async {
    if (!embedder.gate.isCompleted) embedder.answer();
    container.dispose();
    await database.close();
  });

  Future<void> startANote() async {
    final result = await repositoryOf(container).saveNote(
      Note(
        id: 'n',
        title: 'A note',
        body: bodyText,
        updatedAt: DateTime(2026, 10, 3, 12),
        createdAt: DateTime(2026, 10, 3, 12),
      ),
    );
    expect(result.isOk, isTrue, reason: 'the note must save: $result');
  }

  Future<void> attachAnImage() async {
    final outcome = await container.read(attachmentActionsProvider).attach('n');
    expect(
      outcome.failure,
      isNull,
      reason: 'the attach must succeed: ${outcome.failure}',
    );
    expect(
      outcome.attachmentId,
      isNotNull,
      reason: 'a successful attach must name the row it stored',
    );
    expect(
      await database.attachmentCount(),
      1,
      reason: 'the image has to be stored, or the rest proves nothing',
    );
  }

  Future<int> pendingInStorage() =>
      database.pendingEmbeddingCount(embedder.providerId);

  test('attaching an image queues its recognised passages for embedding', () async {
    await startANote();

    await attachAnImage();

    await waitFor(
      () => embedder.texts.contains(recognisedParagraph),
      describe: () =>
          'the indexer was never asked to embed the image\'s passage, so the '
          'words in the image become searchable by meaning only after a later '
          'note save. Texts asked for: ${embedder.texts}',
    );

    embedder.answer();
  });

  test('a failed read still hands the editor the stored attachment', () async {
    final ownContainer = createTestContainer(
      database,
      embedder: embedder,
      imagePicker: picker,
      textExtractor: const _RefusingExtractor(),
    );
    final ownRepository = repositoryOf(ownContainer);
    await ownRepository.saveNote(
      Note(
        id: 'n',
        title: 'A note',
        body: bodyText,
        updatedAt: DateTime(2026, 10, 3, 12),
        createdAt: DateTime(2026, 10, 3, 12),
      ),
    );

    final outcome = await ownContainer
        .read(attachmentActionsProvider)
        .attach('n');

    expect(outcome.failure, isA<TextRecognitionFailure>());
    expect(
      outcome.attachmentId,
      isNotNull,
      reason: 'the stored image needs an id so the editor can reference it',
    );
    final stored = await ownRepository.attachmentsOn('n');
    expect(
      stored.valueOrNull?.showable.map((image) => image.id),
      contains(outcome.attachmentId),
    );
    ownContainer.dispose();
  });

  test('the pending count reflects the passages an image added', () async {
    await startANote();

    expect(
      await container.read(pendingIndexCountProvider.future),
      1,
      reason: 'this read also populates the provider cache',
    );

    await attachAnImage();

    expect(
      await container.read(pendingIndexCountProvider.future),
      2,
      reason:
          'a reader looking at the note is told there is work outstanding; '
          'before the fix the count stayed at the value it was first read with, '
          'because the provider did not watch the library revision the attach '
          'bumps',
    );

    embedder.answer();
  });

  test('the count clears when the pass an image started finishes', () async {
    await startANote();
    await attachAnImage();

    final waitingInStorage = await pendingInStorage();
    expect(
      waitingInStorage,
      2,
      reason: 'the work has to be outstanding for the claim to mean anything',
    );
    expect(
      await container.read(pendingIndexCountProvider.future),
      2,
      reason:
          'the note body and the image passage are both waiting, so this is the '
          'number the count has to clear from',
    );

    embedder.answer();

    await waitFor(
      () => container.read(pendingIndexCountProvider).value == 0,
      describe: () =>
          'the pass finished and the count still reports work outstanding. The '
          'count read 2 while the pass was running and nothing re-read it after '
          'the pass. The database held $waitingInStorage passages waiting when '
          'the gate opened; the count says '
          '${container.read(pendingIndexCountProvider).value}.',
    );
  });

  test(
    'removing an image re-reads the count, because no pass is involved',
    () async {
      await startANote();
      await attachAnImage();

      expect(
        await container.read(pendingIndexCountProvider.future),
        2,
        reason: 'the image passage has to be one of the waiting passages',
      );

      final attachments = await repositoryOf(container).attachmentsOn('n');
      final attachmentId = attachments.valueOrNull!.outcomes
          .whereType<ShowableAttachment>()
          .single
          .attachment
          .id;
      await container.read(attachmentActionsProvider).remove(attachmentId);

      expect(
        await container.read(pendingIndexCountProvider.future),
        1,
        reason:
            'one passage is left — the note body — and reading 2 here would '
            'mean the removal served the count cached before it',
      );

      embedder.answer();
    },
  );
}
