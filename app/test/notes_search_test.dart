library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/failure.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/indexer.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/library.dart';
import 'package:synapse_app/domain/repositories.dart';
import 'package:synapse_app/injection.dart';
import 'package:synapse_core/synapse_core.dart';

import 'support/meaning_embedder.dart';
import 'support/test_harness.dart';

Finder searchField() => find.byWidgetPredicate(
  (widget) =>
      widget is TextField &&
      widget.decoration?.labelText == 'Search your notes',
);

Finder resultCards() => find.byType(NoteCard);

Future<void> openSearch(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Search'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> type(WidgetTester tester, String term) async {
  await tester.enterText(searchField(), term);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

List<(int, String, FontWeight?)> markedRuns(WidgetTester tester, Finder card) {
  final runs = <(int, String, FontWeight?)>[];
  for (final element
      in find
          .descendant(of: card, matching: find.byType(RichText))
          .evaluate()) {
    final rich = element.widget as RichText;
    var offset = 0;
    void walk(InlineSpan span) {
      if (span is! TextSpan) return;
      final text = span.text ?? '';
      if (text.isNotEmpty && span.style?.backgroundColor != null) {
        runs.add((offset, text, span.style?.fontWeight));
      }
      offset += text.length;
      for (final child in span.children ?? const <InlineSpan>[]) {
        walk(child);
      }
    }

    walk(rich.text);
  }
  return runs;
}

Future<void> seedNote(
  AppDatabase database, {
  required String id,
  required String title,
  required String body,
  required NoteRepository repository,
}) => repository
    .saveNote(
      Note(
        id: id,
        title: title,
        body: body,
        updatedAt: DateTime(2026, 10, 3),
        createdAt: DateTime(2026, 10, 3),
      ),
    )
    .then((_) {});

class FailingSearchRepository implements NoteRepository {
  FailingSearchRepository(this.inner);

  final NoteRepository inner;

  @override
  Future<Result<List<Note>>> listNotes() => inner.listNotes();

  @override
  Future<Result<List<Chunk>>> pendingChunks({int limit = 64}) =>
      inner.pendingChunks(limit: limit);

  @override
  Future<Result<List<RetrievedPassage>>> searchKeyword(
    String query, {
    int limit = 20,
  }) async => const Err(StorageFailure('the keyword index could not be read'));

  @override
  Future<Result<Set<String>>> noteIdsForScope(SearchScope scope) =>
      inner.noteIdsForScope(scope);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class NeverAnsweringSearchRepository implements NoteRepository {
  NeverAnsweringSearchRepository(this.inner);

  final NoteRepository inner;
  final Completer<void> _never = Completer<void>();

  @override
  Future<Result<List<Note>>> listNotes() => inner.listNotes();

  @override
  Future<Result<List<Chunk>>> pendingChunks({int limit = 64}) =>
      inner.pendingChunks(limit: limit);

  @override
  Future<Result<List<RetrievedPassage>>> searchKeyword(
    String query, {
    int limit = 20,
  }) async {
    await _never.future;
    return const Ok(<RetrievedPassage>[]);
  }

  @override
  Future<Result<Set<String>>> noteIdsForScope(SearchScope scope) =>
      inner.noteIdsForScope(scope);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('a query sharing no words with a note still finds that note', () {
    testWidgets('the result is on screen and says meaning found it', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final embedder = MeaningEmbedder();
      final container = createTestContainer(database, embedder: embedder);
      await seedNote(
        database,
        id: MeaningEmbedder.noteId,
        title: 'Kettle',
        body: MeaningEmbedder.noteBody,
        repository: repositoryOf(container),
      );
      await NoteIndexer(
        repository: repositoryOf(container),
        embedder: embedder,
        vectorSearch: container.read(vectorSearchProvider),
      ).indexPending();

      await pumpApp(tester, database, embedder: embedder);
      await openSearch(tester);
      await type(tester, MeaningEmbedder.paraphrase);

      expect(resultCards(), findsOneWidget);
      expect(
        find.text(MeaningEmbedder.noteBody, findRichText: true),
        findsOneWidget,
      );
      expect(find.textContaining('matched on meaning'), findsOneWidget);
    });
  });

  group('each result says which half of retrieval found it', () {
    testWidgets('words, when the two share a word', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'The spare key is under the third flowerpot.',
        repository: repositoryOf(container),
      );

      await pumpApp(tester, database);
      await openSearch(tester);
      await type(tester, 'flowerpot');

      expect(resultCards(), findsOneWidget);
      expect(find.textContaining('matched on keywords'), findsOneWidget);
    });
  });

  group('the query terms are marked in the result', () {
    testWidgets('the term is painted, and at the passage offset it came from', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'The spare key is under the third flowerpot.',
        repository: repositoryOf(container),
      );

      await pumpApp(tester, database);
      await openSearch(tester);
      await type(tester, 'flowerpot');

      expect(markedRuns(tester, resultCards()), [
        (33, 'flowerpot', FontWeight.w600),
      ]);
    });

    testWidgets('the mark is anchored to the passage, not to the note', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      final repository = DriftNoteRepository(
        database: database,
        embeddingProviderId: LocalHashEmbeddingProvider().providerId,
        chunker: const TextChunker(
          ChunkingConfig(targetChars: 40, maxChars: 60, overlapChars: 0),
        ),
      );
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body:
            'The spare key is under the third flowerpot.\n\n'
            'The shed key is in the tin.',
        repository: repository,
      );

      await pumpApp(tester, database, repository: repository);
      await openSearch(tester);
      await type(tester, 'key');

      final marked = markedRuns(
        tester,
        resultCards(),
      ).map((run) => (run.$1, run.$2)).toSet();
      expect(marked, {(10, 'key'), (9, 'key')});
    });

    testWidgets('a word the query does not contain is not marked', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'The spare key is under the third flowerpot.',
        repository: repositoryOf(container),
      );

      await pumpApp(tester, database);
      await openSearch(tester);
      await type(tester, 'drivetrain');

      expect(resultCards(), findsNothing);
      expect(markedRuns(tester, find.byType(MaterialApp)), isEmpty);
    });
  });

  group('empty, loading and no-results are three distinct states', () {
    testWidgets('empty is the invitation, before anything is typed', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpApp(tester, database);
      await openSearch(tester);

      expect(find.textContaining('Type a word or a phrase'), findsOneWidget);
      expect(
        find.textContaining('Nothing in your notes matches'),
        findsNothing,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(resultCards(), findsNothing);
    });

    testWidgets('loading is a spinner while the search runs', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      final repository = NeverAnsweringSearchRepository(
        repositoryOf(container),
      );

      await pumpApp(tester, database, repository: repository);
      await openSearch(tester);
      await tester.enterText(searchField(), 'flowerpot');
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.textContaining('Type a word or a phrase'), findsNothing);
      expect(
        find.textContaining('Nothing in your notes matches'),
        findsNothing,
      );
    });

    testWidgets('no-results names the query that found nothing', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'The spare key is under the third flowerpot.',
        repository: repositoryOf(container),
      );

      await pumpApp(tester, database);
      await openSearch(tester);
      await type(tester, 'drivetrain');

      expect(find.text('No matches'), findsOneWidget);
      expect(find.textContaining('drivetrain'), findsWidgets);
      expect(find.textContaining('Type a word or a phrase'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });

  group('a broken search says so rather than spinning', () {
    testWidgets('a storage failure reaches the screen', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'The spare key is under the third flowerpot.',
        repository: repositoryOf(container),
      );
      final repository = FailingSearchRepository(repositoryOf(container));

      await pumpApp(tester, database, repository: repository);
      await openSearch(tester);
      await type(tester, 'flowerpot');

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(
        find.text('Could not read your notes. Restart the app.'),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.textContaining('Type a word or a phrase'), findsNothing);
    });
  });

  group('a result is announced with its reason and its source note', () {
    testWidgets('the card names the note it came from and why it matched', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'The spare key is under the third flowerpot.',
        repository: repositoryOf(container),
      );

      await pumpApp(tester, database);
      await openSearch(tester);
      await type(tester, 'flowerpot');

      final card = resultCards();
      expect(card, findsOneWidget);
      final label = tester.getSemantics(card).getSemanticsData().label;

      expect(label, contains('Probe note'));
      expect(label, contains('matched on keywords'));
      handle.dispose();
    });
  });
}
