library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/library.dart';
import 'package:synapse_app/presentation/notebook/library_providers.dart';
import 'package:synapse_app/presentation/notebook/notes_providers.dart';

import 'support/test_harness.dart';

Note noteHolding(String id, String word) => Note(
  id: id,
  title: 'Note $id',
  body: 'The $word needs replacing before the next batch.',
  updatedAt: DateTime(2026, 10, 3),
  createdAt: DateTime(2026, 10, 3),
);

void main() {
  test('deleting the notebook a search is narrowed to', () async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final container = createTestContainer(database);
    final repository = repositoryOf(container);
    final actions = container.read(libraryActionsProvider);

    await repository.saveNote(noteHolding('espresso', 'descaler'));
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

  test('the last note losing the tag a search is narrowed to', () async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final container = createTestContainer(database);
    final repository = repositoryOf(container);
    final actions = container.read(libraryActionsProvider);

    await repository.saveNote(noteHolding('espresso', 'descaler'));
    await actions.setTags('espresso', ['kitchen']);

    container
        .read(searchScopeProvider.notifier)
        .set(SearchScope.tag('kitchen'));
    container.read(searchProvider.notifier).search('descaler');
    final narrowed = await container.read(searchProvider.future);
    expect(narrowed.passages.map((p) => p.noteId), contains('espresso'));

    await actions.setTags('espresso', const <String>[]);

    final after = await container.read(searchProvider.future);
    expect(
      after.passages.map((p) => p.noteId),
      contains('espresso'),
      reason:
          'the scope still names a tag no note carries, so the search finds nothing '
          'while the note is present',
    );
  });

  test(
    'the scope in force is what the control shows and the search uses',
    () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      final repository = repositoryOf(container);
      final actions = container.read(libraryActionsProvider);

      await repository.saveNote(noteHolding('espresso', 'descaler'));
      final notebookId = (await actions.addNotebook('Work'))!;
      await actions.setNotebook('espresso', notebookId);
      container
          .read(searchScopeProvider.notifier)
          .set(SearchScope.notebook(notebookId));

      await container.read(notebooksProvider.future);
      expect(container.read(effectiveScopeProvider).isNarrowed, isTrue);

      await actions.removeNotebook(notebookId);
      await container.read(notebooksProvider.future);

      expect(container.read(searchScopeProvider), isA<NotebookScope>());
      expect(
        container.read(effectiveScopeProvider),
        SearchScope.all,
        reason: 'nothing may narrow a search to something that does not exist',
      );
    },
  );
}
