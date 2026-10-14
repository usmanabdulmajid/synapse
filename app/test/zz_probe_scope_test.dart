library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/library.dart';
import 'package:synapse_app/presentation/notebook/library_providers.dart';
import 'package:synapse_app/presentation/notebook/notes_providers.dart';

import 'support/test_harness.dart';

void main() {
  test('probe: deleting the notebook a search is narrowed to', () async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final container = createTestContainer(database);
    final repository = repositoryOf(container);
    final actions = container.read(libraryActionsProvider);

    await repository.saveNote(
      Note(
        id: 'espresso',
        title: 'Espresso',
        body: 'The descaler needs replacing before the next batch.',
        updatedAt: DateTime(2026, 10, 3),
        createdAt: DateTime(2026, 10, 3),
      ),
    );
    final notebookId = (await actions.addNotebook('Work'))!;
    await actions.setNotebook('espresso', notebookId);

    container
        .read(searchScopeProvider.notifier)
        .set(SearchScope.notebook(notebookId));
    container.read(searchProvider.notifier).search('descaler');
    final narrowed = await container.read(searchProvider.future);
    expect(narrowed.passages.map((p) => p.noteId), contains('espresso'));

    await actions.removeNotebook(notebookId);

    final notes = await repository.listNotes();
    final ids = notes.getOrElse((f) => throw f.userMessage).map((n) => n.id);
    expect(ids, contains('espresso'));

    final after = await container.read(searchProvider.future);
    expect(
      after.passages.map((p) => p.noteId),
      contains('espresso'),
      reason:
          'the scope still points at a deleted notebook, so the search finds nothing '
          'while every note is present',
    );
  });
}
