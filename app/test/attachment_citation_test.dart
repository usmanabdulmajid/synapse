library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/data/vector_search_service.dart';
import 'package:synapse_app/domain/ask_question.dart';
import 'package:synapse_app/domain/attachment_picker.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/repositories.dart';

import 'support/image_bytes.dart';
import 'support/test_harness.dart';

const String attachmentLog =
    'The pressure was set to 1.2 bar at the last annual service, and the '
    'expansion vessel was recharged.';

class _EchoesMarkerOne implements LlmProvider {
  @override
  String get providerId => 'scripted';

  @override
  Future<bool> isConfigured() async => true;

  @override
  Stream<Result<String>> streamCompletion(String prompt) async* {
    yield const Ok('The pressure was set to 1.2 bar [1].');
  }
}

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

  test(
    'a citation of recognised text names its attachment and its offsets',
    () async {
      await repository.saveNote(
        Note(
          id: 'boiler',
          title: 'Boiler',

          body: 'Keys are on the hook by the door.',
          updatedAt: DateTime(2026, 10, 3),
          createdAt: DateTime(2026, 10, 3),
        ),
      );
      final attached = await repository.attachImage(
        noteId: 'boiler',
        picked: PickedImage(pngWithText(attachmentLog)),
      );
      final attachmentId = attached.valueOrNull?.id;
      expect(attachmentId, isNotNull, reason: 'the image must be stored first');

      final embedder = LocalHashEmbeddingProvider();
      final vectorSearch = VectorSearchService(
        database: database,
        providerId: embedder.providerId,
      );

      await vectorSearch.refresh();

      final ask = AskQuestion(
        repository: repository,
        vectorSearch: vectorSearch,
        llm: _EchoesMarkerOne(),
        embedder: embedder,
      );

      Answer? answer;
      await for (final event in ask(
        'What did the expansion vessel record say?',
      )) {
        if (event is AnswerComplete) answer = event.answer;
      }

      expect(answer, isNotNull);
      expect(
        answer!.citations,
        isNotEmpty,
        reason: 'the marker the model echoed must resolve to a real passage',
      );
      final citation = answer.citations.first;
      expect(
        citation.attachmentId,
        attachmentId,
        reason:
            'a citation of recognised text must say which attachment it came '
            'from, so tapping it opens the image rather than the note',
      );
      expect(citation.noteId, 'boiler');

      final found = await repository.attachmentsOn('boiler');
      final bytes = found.valueOrNull!.showable.single.bytes;
      final recognised = imageTextIn(bytes);
      expect(
        recognised.substring(citation.start, citation.end),
        citation.snippet,
        reason:
            'cutting the attachment with the citation offsets must produce the '
            'cited passage',
      );
      expect(
        citation.end,
        greaterThan('Keys are on the hook by the door.'.length),
        reason: 'the offsets are outside the note body entirely',
      );
    },
  );
}
