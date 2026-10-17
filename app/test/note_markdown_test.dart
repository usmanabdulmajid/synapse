library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/domain/entities.dart';

import 'support/note_body.dart';
import 'support/test_harness.dart';

const markdownBody = r'''
# Shopping

- milk
- *eggs*
- **bread**

Use \* to escape a marker.
''';

const plainBody = 'Buy a descaler for the espresso machine on Saturday.';

Future<void> seedNote(
  AppDatabase database, {
  required String id,
  required String title,
  required String body,
}) async {
  await DriftNoteRepository(
    database: database,
    embeddingProviderId: LocalHashEmbeddingProvider().providerId,
  ).saveNote(
    Note(
      id: id,
      title: title,
      body: body,
      updatedAt: DateTime(2026, 10, 3),
      createdAt: DateTime(2026, 10, 3),
    ),
  );
}

Future<void> openNote(
  WidgetTester tester,
  AppDatabase database,
  String id,
) async {
  await pumpApp(tester, database, initialLocation: '/notes/$id');
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> chooseEditorAction(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip('More note actions'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> tapRead(WidgetTester tester) =>
    chooseEditorAction(tester, 'Read note');

Future<void> tapEdit(WidgetTester tester) =>
    chooseEditorAction(tester, 'Edit note');

Future<void> closeEditor(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Close note'));
  await tester.pumpAndSettle();
}

String editorBodyText(WidgetTester tester) => bodyText(tester);

List<InlineSpan> _childrenOf(InlineSpan? span) =>
    span is TextSpan ? (span.children ?? const <InlineSpan>[]) : const [];

List<InlineSpan> flatten(InlineSpan span) => [
  span,
  for (final child in _childrenOf(span)) ...flatten(child),
];

List<TextSpan> drawnSpans(RichText rich) {
  final root = rich.text;
  return [
    for (final span in flatten(root))
      if (span is TextSpan && !identical(span, root)) span,
  ];
}

List<String> drawnRuns(WidgetTester tester) => [
  for (final element in find.byType(RichText).evaluate())
    (element.widget as RichText).text.toPlainText(),
];

List<RichText> renderedRuns(WidgetTester tester) => tester
    .widgetList<RichText>(
      find.descendant(
        of: find.byType(MarkdownView),
        matching: find.byType(RichText),
      ),
    )
    .toList();

const checklistBody = '- [ ] milk\n- [x] eggs\n';

RichText runOf(WidgetTester tester, String plain) =>
    renderedRuns(tester).firstWhere((rich) => rich.text.toPlainText() == plain);

TextStyle? styleOf(RichText rich, String part) {
  for (final parent in [rich.text, ...drawnSpans(rich)]) {
    for (final child in _childrenOf(parent)) {
      if (child is TextSpan && child.text == part) return child.style;
    }
  }
  return null;
}

bool hasItalic(RichText rich) =>
    drawnSpans(rich).any((span) => span.style?.fontStyle == FontStyle.italic);

void main() {
  group('reading a note with markup', () {
    testWidgets('a heading, a list and emphasis render as such', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'shopping',
        title: 'Shopping',
        body: markdownBody,
      );

      await openNote(tester, database, 'shopping');
      await tester.tap(find.byTooltip('More note actions'));
      await tester.pumpAndSettle();
      expect(
        find.text('Read note'),
        findsOneWidget,
        reason: 'the read view is reachable from the note',
      );
      await tester.tap(find.text('Read note'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('# Shopping'),
        findsNothing,
        reason: 'the heading marker is still on screen, so nothing rendered',
      );
      expect(drawnRuns(tester), contains('Shopping'));
      expect(drawnRuns(tester), contains('milk'));
      expect(drawnRuns(tester), contains('eggs'));
      expect(drawnRuns(tester), contains('bread'));
      expect(drawnRuns(tester), contains('•'));

      final headingSize = drawnSpans(runOf(tester, 'Shopping'))
          .map((span) => span.style?.fontSize)
          .whereType<double>()
          .single;
      final bodySize = drawnSpans(runOf(tester, 'milk'))
          .map((span) => span.style?.fontSize)
          .whereType<double>()
          .first;
      expect(
        headingSize,
        greaterThan(bodySize),
        reason: 'the heading rendered at body size, so the level was ignored',
      );

      final eggs = runOf(tester, 'eggs');
      expect(styleOf(eggs, 'eggs')?.fontStyle, FontStyle.italic);
      final bread = runOf(tester, 'bread');
      expect(styleOf(bread, 'bread')?.fontWeight, FontWeight.w700);
    });

    testWidgets('a checklist renders as a checkbox, not as its characters', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(database, id: 'list', title: 'List', body: checklistBody);

      await openNote(tester, database, 'list');
      await tapRead(tester);

      expect(drawnRuns(tester), contains('milk'));
      expect(drawnRuns(tester), contains('eggs'));
      expect(
        find.textContaining('[ ]'),
        findsNothing,
        reason: 'the box characters reached the screen',
      );
      expect(
        find.textContaining('[x]'),
        findsNothing,
        reason: 'the box characters reached the screen',
      );

      expect(find.byIcon(LucideIcons.square_check), findsOneWidget);
      expect(find.byIcon(LucideIcons.square), findsOneWidget);
    });

    testWidgets('editing still shows and holds the typed text', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'shopping',
        title: 'Shopping',
        body: markdownBody,
      );

      await openNote(tester, database, 'shopping');

      expect(
        editorBodyText(tester),
        contains('Shopping'),
        reason: 'the editor must show the note it opened',
      );
      expect(editorBodyText(tester), contains('milk'));
      expect(editorBodyText(tester), contains('eggs'));

      var stored = await DriftNoteRepository(
        database: database,
        embeddingProviderId: LocalHashEmbeddingProvider().providerId,
      ).getNote('shopping');
      expect(
        stored.valueOrNull?.body,
        markdownBody,
        reason: 'opening a note rewrote it',
      );

      await tapRead(tester);
      await tapEdit(tester);
      expect(editorBodyText(tester), contains('milk'));
      stored = await DriftNoteRepository(
        database: database,
        embeddingProviderId: LocalHashEmbeddingProvider().providerId,
      ).getNote('shopping');
      expect(
        stored.valueOrNull?.body,
        markdownBody,
        reason: 'a round trip through the read view rewrote the note',
      );
    });

    testWidgets('a read view that is left again saves the same text', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'shopping',
        title: 'Shopping',
        body: markdownBody,
      );

      await openNote(tester, database, 'shopping');
      await tapRead(tester);
      await closeEditor(tester);

      final stored = await DriftNoteRepository(
        database: database,
        embeddingProviderId: LocalHashEmbeddingProvider().providerId,
      ).getNote('shopping');
      expect(
        stored.valueOrNull?.body,
        markdownBody,
        reason: 'reading a note rewrote it',
      );
    });
  });

  group('reading a note with no markup', () {
    testWidgets('renders as it did before markdown existed', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'espresso',
        title: 'Espresso',
        body: plainBody,
      );

      await openNote(tester, database, 'espresso');
      await tapRead(tester);

      expect(
        find.byType(MarkdownView),
        findsNothing,
        reason: 'a note with no markup went through the renderer',
      );
      expect(find.text(plainBody), findsOneWidget);
      expect(renderedBody(plainBody), isNull);
    });
  });

  group('escaping', () {
    testWidgets('the read view says how to escape a marker', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'espresso',
        title: 'Espresso',
        body: plainBody,
      );

      await openNote(tester, database, 'espresso');
      await tapRead(tester);

      expect(find.textContaining('put a backslash'), findsOneWidget);
      expect(find.textContaining('backticks'), findsOneWidget);

      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('put a backslash'),
        findsNothing,
        reason: 'the hint is shown once, not on every read',
      );
    });

    testWidgets('a backslash keeps the marker as text', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'escaped',
        title: 'Escaped',
        body: r'A footnote marker \* and a literal \# hash.',
      );

      await openNote(tester, database, 'escaped');
      await tapRead(tester);

      final run = drawnRuns(tester)
          .firstWhere((text) => text.contains('footnote marker'));
      expect(run, contains('*'));
      expect(run, contains('#'));
      expect(run, isNot(contains(r'\*')));
      expect(
        hasItalic(runOf(tester, run)),
        isFalse,
        reason: 'an escaped marker must not italicise the text around it',
      );

      final stored = await DriftNoteRepository(
        database: database,
        embeddingProviderId: LocalHashEmbeddingProvider().providerId,
      ).getNote('escaped');
      expect(stored.valueOrNull?.body, contains(r'\*'));
    });

    testWidgets('a code span quotes an unescaped marker', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'quoted',
        title: 'Quoted',
        body: 'The bold marker is `**like this**` in markdown.',
      );

      await openNote(tester, database, 'quoted');
      await tapRead(tester);

      final runs = renderedRuns(tester);
      final spans = [for (final rich in runs) ...drawnSpans(rich)];
      expect(
        spans.map((span) => span.text),
        contains('**like this**'),
        reason:
            'the code span was not drawn as its own span: '
            '${spans.map((span) => span.text).toList()}',
      );
      expect(
        spans.any((span) => span.text == 'like this'),
        isFalse,
        reason: 'a marker inside backticks was treated as markup',
      );
      final quoted = spans.firstWhere((span) => span.text == '**like this**');
      expect(quoted.style?.fontWeight, isNot(FontWeight.w700));
      expect(quoted.style?.fontStyle, isNot(FontStyle.italic));
    });
  });

  group('the note card preview', () {
    testWidgets('a plain preview is the plain Text it always was', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'espresso',
        title: 'Espresso',
        body: plainBody,
      );

      await pumpApp(tester, database);

      expect(find.text(plainBody), findsOneWidget);

      final runs = tester
          .widgetList<RichText>(
            find.descendant(
              of: find.byType(NoteCard),
              matching: find.byType(RichText),
            ),
          )
          .where((rich) => rich.text.toPlainText() == plainBody)
          .toList();
      expect(runs, hasLength(1));
      expect(hasItalic(runs.single), isFalse);
    });

    testWidgets('a preview with emphasis applies it', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'shopping',
        title: 'Groceries',
        body: '*eggs* and **bread**',
      );

      await pumpApp(tester, database);

      final preview = tester
          .widgetList<RichText>(
            find.descendant(
              of: find.byType(NoteCard),
              matching: find.byType(RichText),
            ),
          )
          .firstWhere((rich) => rich.text.toPlainText() == 'eggs and bread');
      expect(
        styleOf(preview, 'eggs')?.fontStyle,
        FontStyle.italic,
        reason: 'the preview did not render the emphasis it previews',
      );
      expect(styleOf(preview, 'bread')?.fontWeight, FontWeight.w700);
      expect(
        renderedBody('*eggs*'),
        isNotNull,
        reason: 'a preview with emphasis must take the renderer path',
      );
      expect(renderedBody(plainBody), isNull);
    });
  });
}
