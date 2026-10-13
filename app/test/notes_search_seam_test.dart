library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/domain/entities.dart';

import 'support/test_harness.dart';

void main() {
  late DriftNoteRepository repository;

  setUp(() {
    final database = createTestDatabase();
    addTearDown(database.close);
    repository = DriftNoteRepository(
      database: database,
      embeddingProviderId: LocalHashEmbeddingProvider().providerId,
    );
  });

  test(
    'a note saved with no indexing step is found by keyword at once',
    () async {
      const keyword = 'descaler';
      final note = Note(
        id: 'espresso',
        title: 'Espresso machine',
        body: 'I should buy $keyword for the espresso machine.',
        updatedAt: DateTime(2026, 10, 3),
        createdAt: DateTime(2026, 10, 3),
      );

      final saved = await repository.saveNote(note);
      expect(
        saved.isOk,
        isTrue,
        reason: 'the save must succeed before it counts',
      );

      final hits = (await repository.searchKeyword(keyword)).valueOrNull;
      expect(hits, isNotNull);
      expect(
        hits!.map((hit) => hit.noteId),
        contains('espresso'),
        reason:
            'the note was saved and is not in the keyword index, so the save '
            'path has stopped indexing synchronously',
      );
    },
  );

  test('an edited note is findable by its new text at once', () async {
    final note = Note(
      id: 'bike',
      title: 'Bike',
      body: 'The saddle needs replacing.',
      updatedAt: DateTime(2026, 10, 3),
      createdAt: DateTime(2026, 10, 3),
    );
    await repository.saveNote(note);

    await repository.saveNote(
      Note(
        id: 'bike',
        title: 'Bike',
        body: 'The saddle needs replacing. The chain is worn out.',
        updatedAt: DateTime(2026, 10, 4),
        createdAt: note.createdAt,
      ),
    );

    final hits = (await repository.searchKeyword('chain')).valueOrNull;
    expect(hits, isNotEmpty);
    expect(hits!.first.noteId, 'bike');
    expect(hits.first.text, contains('chain'));
  });
}
