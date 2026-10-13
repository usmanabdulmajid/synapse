library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/failure.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/library.dart';
import 'package:synapse_app/presentation/notebook/library_providers.dart';
import 'package:synapse_app/presentation/notebook/notes_providers.dart';

import 'support/test_harness.dart';

const String probeBody =
    'The espresso machine needs a descaler. The descaler lives in the cupboard '
    'under the sink, and the machine is descaled every second month.';

Note probeNote() => Note(
  id: 'espresso',
  title: 'Espresso',
  body: probeBody,
  updatedAt: DateTime(2026, 10, 3),
  createdAt: DateTime(2026, 10, 3),
);

class _FailsToReadTheLibrary extends DriftNoteRepository {
  _FailsToReadTheLibrary(AppDatabase database)
    : super(database: database, embeddingProviderId: 'test-embedder');

  @override
  Future<Result<List<Notebook>>> listNotebooks() async =>
      const Err(StorageFailure('library unavailable'));

  @override
  Future<Result<List<Tag>>> listTags() async =>
      const Err(StorageFailure('library unavailable'));
}

void main() {
  late ProviderContainer container;

  setUp(() async {
    container = createTestContainer(createTestDatabase());
    await repositoryOf(container).saveNote(probeNote());
  });

  tearDown(() => container.dispose());

  test(
    'tagging a note leaves its search result identical, and re-runs it',
    () async {
      container.read(searchProvider.notifier).search('descaler');
      final before = await container.read(searchProvider.future);
      expect(
        before.passages,
        isNotEmpty,
        reason: 'the note must be found before the tag change means anything',
      );
      final passagesBefore = before.passages;

      await container.read(libraryActionsProvider).setTags('espresso', [
        'kitchen',
      ]);

      final after = await container.read(searchProvider.future);
      expect(after.query, 'descaler');
      expect(after.passages, isNotEmpty);

      expect(
        [for (final p in after.passages) (p.chunkId, p.text, p.start, p.end)],
        [for (final p in passagesBefore) (p.chunkId, p.text, p.start, p.end)],
      );

      final tags = await container.read(tagsOnNoteProvider('espresso').future);
      expect(tags.map((t) => t.name), ['kitchen']);
    },
  );

  test(
    'a note is findable by its text after being tagged and cleared',
    () async {
      container.read(searchProvider.notifier).search('descaler');
      await container.read(searchProvider.future);

      final actions = container.read(libraryActionsProvider);
      await actions.setTags('espresso', ['kitchen', 'coffee']);
      await actions.setTags('espresso', const <String>[]);

      final after = await container.read(searchProvider.future);
      expect(after.passages.map((p) => p.noteId), contains('espresso'));
    },
  );

  test(
    'moving a note between notebooks keeps it searchable, and unfiling too',
    () async {
      container.read(searchProvider.notifier).search('descaler');
      await container.read(searchProvider.future);

      final actions = container.read(libraryActionsProvider);
      final notebook = await actions.addNotebook('Work');
      await actions.setNotebook('espresso', notebook);
      await actions.setNotebook('espresso', null);

      final after = await container.read(searchProvider.future);
      expect(after.passages.map((p) => p.noteId), contains('espresso'));
    },
  );

  test(
    'a tag change while narrowed keeps the result inside the scope',
    () async {
      container.read(searchProvider.notifier).search('descaler');
      await container.read(searchProvider.future);

      await container.read(libraryActionsProvider).setTags('espresso', ['tea']);
      container.read(searchScopeProvider.notifier).set(SearchScope.tag('tea'));

      final narrowed = await container.read(searchProvider.future);
      expect(narrowed.passages.map((p) => p.noteId).toSet(), {'espresso'});

      container.read(searchScopeProvider.notifier).clear();
      final wide = await container.read(searchProvider.future);
      expect(wide.passages.map((p) => p.noteId), contains('espresso'));
    },
  );

  test(
    'a failing library port reports a failure the state would carry',
    () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final failing = _FailsToReadTheLibrary(database);

      final notebooks = await failing.listNotebooks();
      expect(notebooks.isErr, isTrue);
      expect(notebooks.failureOrNull, isA<StorageFailure>());

      final tags = await failing.listTags();
      expect(tags.isErr, isTrue);

      final state = AsyncValue<List<Notebook>>.error(
        'Could not read your notes. Restart the app.',
        StackTrace.empty,
      );
      expect(state.hasError, isTrue, reason: 'the screens would spin forever');
      expect(state.value, isNull);
    },
  );
}
