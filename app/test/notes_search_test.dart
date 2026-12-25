library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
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
import 'package:synapse_app/presentation/match_label.dart';
import 'package:synapse_core/synapse_core.dart';

import 'support/meaning_embedder.dart';
import 'support/test_harness.dart';
import 'support/strings.dart';

Finder searchField() => find.byWidgetPredicate(
  (widget) =>
      widget is TextField && widget.decoration?.hintText == 'Search your notes',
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
    Set<String>? noteIds,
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
    Set<String>? noteIds,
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

RetrievedPassage passageWith({int? keywordRank, int? vectorRank}) =>
    RetrievedPassage(
      chunkId: 'chunk',
      noteId: 'note',
      text: 'the passage',
      start: 0,
      end: 11,
      score: 0.0123,
      keywordRank: keywordRank,
      vectorRank: vectorRank,
    );

void main() {
  group('the match reason', () {
    test('each half of retrieval becomes a sentence, and both becomes one', () {
      expect(
        matchLabelFor(englishStrings, passageWith(keywordRank: 1)),
        'Matched by keywords',
      );
      expect(
        matchLabelFor(englishStrings, passageWith(vectorRank: 2)),
        'Matched by word vectors',
      );
      expect(
        matchLabelFor(
          englishStrings,
          passageWith(keywordRank: 1, vectorRank: 3),
        ),
        'Matched by both',
      );

      expect(matchLabelFor(englishStrings, passageWith()), 'Matched');
    });

    test('the label carries no fused score', () {
      final label = matchLabelFor(
        englishStrings,
        passageWith(keywordRank: 1, vectorRank: 2),
      );
      expect(
        label,
        isNot(matches(RegExp(r'\d\.\d'))),
        reason: 'a fused score is an ordering device, not user-facing metadata',
      );
    });
  });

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

      expect(
        tester.widget<NoteCard>(resultCards()).caption,
        contains('Matched by word vectors'),
      );
      expect(tester.widget<NoteCard>(resultCards()).semanticsHint, isNull);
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
      expect(
        tester.widget<NoteCard>(resultCards()).caption,
        contains('Matched by keywords'),
      );
      expect(tester.widget<NoteCard>(resultCards()).semanticsHint, isNull);
    });
  });

  group('a result is the note, drawn as every other note card', () {
    testWidgets('the card is the note, and quotes the passage it matched', (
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

      final card = tester.widget<NoteCard>(resultCards());
      expect(card.title, 'Probe note');
      expect(card.preview, isNotNull);

      expect(card.snippet, isNotNull);
      expect(card.snippet!.text, contains('flowerpot'));
      expect(card.snippet!.marks, isNotEmpty);
      expect(card.caption, contains('Matched by'));

      final painted = <String>[];
      void collect(InlineSpan span) {
        if (span is TextSpan) {
          if (span.text != null &&
              span.style?.fontWeight == FontWeight.w600 &&
              span.text!.trim().isNotEmpty) {
            painted.add(span.text!);
          }
          for (final child in span.children ?? const <InlineSpan>[]) {
            collect(child);
          }
        }
      }

      final snippet = tester
          .widgetList<RichText>(
            find.descendant(of: resultCards(), matching: find.byType(RichText)),
          )
          .firstWhere((rich) => rich.text.toPlainText().contains('flowerpot'));
      collect(snippet.text);
      expect(
        painted.join(),
        contains('flowerpot'),
        reason: 'the query term is not painted in the snippet',
      );
    });

    testWidgets('a checklist hit draws its box where the index stored a dash', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await seedNote(
        database,
        id: 'list',
        title: 'Shopping',
        body: '- [ ] milk\n- [x] eggs\n',
        repository: repositoryOf(container),
      );

      await pumpApp(tester, database);
      await openSearch(tester);
      await type(tester, 'milk');

      final card = tester.widget<NoteCard>(resultCards());
      expect(card.snippet, isNotNull);

      expect(card.snippet!.text, contains('- milk'));

      final rendered = tester
          .widgetList<RichText>(
            find.descendant(
              of: find.byType(MarkedText),
              matching: find.byType(RichText),
            ),
          )
          .firstWhere((rich) => rich.text.toPlainText().contains('milk'));
      expect(
        rendered.text.toPlainText(),
        isNot(contains('- milk')),
        reason: 'the dash is the index\'s spelling of a box, not the box',
      );

      final boxes = tester
          .widgetList<Icon>(
            find.descendant(
              of: find.byType(MarkedText),
              matching: find.byType(Icon),
            ),
          )
          .toList();
      expect(boxes, hasLength(2));
      expect(boxes[0].icon, LucideIcons.square);
      expect(boxes[1].icon, LucideIcons.square_check);

      expect(
        boxes[0].color,
        SynapsePaperTone.neutral.ink.withValues(
          alpha: SynapsePaperTone.quietInk,
        ),
      );
    });

    testWidgets('a note with two matching passages is one card', (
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

      expect(resultCards(), findsOneWidget);
      expect(tester.widget<NoteCard>(resultCards()).title, 'Probe note');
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

      expect(label, contains('Matched by keywords'));
      handle.dispose();
    });
  });
}
