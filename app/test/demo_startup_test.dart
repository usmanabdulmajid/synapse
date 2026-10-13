library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/indexer.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/data/sample_notebook.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/injection.dart';
import 'package:synapse_app/main.dart';

import 'support/test_harness.dart';

class RecordingDemoNotebook extends DemoNotebook {
  RecordingDemoNotebook({required super.repository, required super.indexer});

  int loadCalls = 0;

  @override
  Future<Result<IndexSummary>> load({bool replaceExisting = false}) {
    loadCalls++;
    return super.load(replaceExisting: replaceExisting);
  }
}

void main() {
  late AppDatabase database;
  late DriftNoteRepository repository;
  late LocalHashEmbeddingProvider embedder;
  late RecordingDemoNotebook demo;

  void buildFixture() {
    database = createTestDatabase();
    addTearDown(database.close);
    embedder = LocalHashEmbeddingProvider();
    repository = DriftNoteRepository(
      database: database,
      embeddingProviderId: embedder.providerId,
    );
    demo = RecordingDemoNotebook(
      repository: repository,
      indexer: NoteIndexer(repository: repository, embedder: embedder),
    );
  }

  Future<void> saveUserNote(String id) => repository
      .saveNote(
        Note(
          id: id,
          title: 'Mine',
          body: 'A note I wrote myself.',
          updatedAt: DateTime(2026, 10, 3),
          createdAt: DateTime(2026, 10, 3),
        ),
      )
      .then((_) {});

  group('DemoStartup', () {
    setUp(buildFixture);

    test('does nothing when seeding is disabled', () async {
      final runner = DemoStartup(demo: demo, seedOnStartup: false);

      final result = await runner.run();

      expect(result.valueOrNull, 0);

      expect(demo.loadCalls, 0);
      expect((await repository.listNotes()).valueOrNull, isEmpty);
    });

    test('seeds an empty notebook', () async {
      final runner = DemoStartup(demo: demo, seedOnStartup: true);

      final result = await runner.run();

      expect(result.isOk, isTrue);
      expect(result.valueOrNull, sampleNotebook.length);
      expect(
        (await repository.listNotes()).valueOrNull,
        hasLength(sampleNotebook.length),
      );
      expect(demo.loadCalls, 1);
    });

    test('leaves a notebook that already has notes alone', () async {
      await saveUserNote('mine');
      final runner = DemoStartup(demo: demo, seedOnStartup: true);

      final result = await runner.run();

      expect(result.valueOrNull, 0);
      expect(demo.loadCalls, 0, reason: 'the seeder must not even be called');
      final notes = (await repository.listNotes()).valueOrNull!;
      expect(notes, hasLength(1));
      expect(notes.single.id, 'mine');
    });

    test('seeded notes are indexed, not just written', () async {
      final runner = DemoStartup(
        demo: DemoNotebook(
          repository: repository,
          indexer: NoteIndexer(
            repository: repository,
            embedder: embedder,
            vectorSearch: null,
          ),
        ),
        seedOnStartup: true,
      );

      await runner.run();

      expect(await database.pendingEmbeddingCount(embedder.providerId), 0);
      expect(await database.anyEmbeddingCount(), greaterThan(0));
    });
  });

  group('clearAll', () {
    setUp(buildFixture);

    test('removes samples and user notes alike', () async {
      await demo.load();
      await saveUserNote('mine');
      expect(
        (await repository.listNotes()).valueOrNull,
        hasLength(sampleNotebook.length + 1),
      );

      final result = await demo.clearAll();

      expect(result.valueOrNull, sampleNotebook.length + 1);
      expect((await repository.listNotes()).valueOrNull, isEmpty);
    });

    test('an empty notebook clears cleanly', () async {
      final result = await demo.clearAll();

      expect(result.isOk, isTrue);
      expect(result.valueOrNull, 0);
    });
  });

  group('the notes list on a seeded demo', () {
    testWidgets('says where the samples came from', (tester) async {
      final db = createTestDatabase();
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),

            isPublicDemoProvider.overrideWithValue(true),
          ],
          child: const SynapseApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        find.textContaining('sample notes so there is something to search'),
        findsOneWidget,
      );
      expect(find.text('Got it'), findsOneWidget);
    });
  });
}
