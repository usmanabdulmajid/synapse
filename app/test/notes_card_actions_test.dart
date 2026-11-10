library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/note_sharing.dart';

import 'support/test_harness.dart';

const String noteId = 'probe';
const String noteTitle = 'Probe note';
const String noteBody = 'The spare key is under the third flowerpot.';

Future<void> seedOneNote(AppDatabase database) async {
  final when = DateTime(2026, 10, 14);
  await repositoryOf(createTestContainer(database)).saveNote(
    Note(
      id: noteId,
      title: noteTitle,
      body: noteBody,
      updatedAt: when,
      createdAt: when,
    ),
  );
}

class RecordingNoteSharer implements NoteSharer {
  final List<({String title, String body})> calls =
      <({String title, String body})>[];

  NoteShareOutcome answer = const NoteShared();

  @override
  Future<NoteShareOutcome> share({
    required String title,
    required String body,
  }) async {
    calls.add((title: title, body: body));
    return answer;
  }
}

Finder cardFor([String title = noteTitle]) =>
    find.widgetWithText(NoteCard, title);

Future<void> dragCardOnto(
  WidgetTester tester,
  Finder card,
  NoteCardAction action,
) async {
  final sheet = tester.getRect(
    find.descendant(of: card, matching: find.byKey(noteCardGestureKey)),
  );
  final layout = NoteCardActionsLayout(
    width: sheet.width,
    actions: NoteCardAction.values,
    textDirection: TextDirection.ltr,
  );
  final circle = layout.circleOf(action);

  final gesture = await tester.startGesture(
    sheet.topLeft + SynapsePaper.restingCorner(sheet.size),
  );
  await tester.pump(SynapseMotion.foldArm + const Duration(milliseconds: 40));
  await tester.pump();
  await gesture.moveTo(
    sheet.topLeft + Offset(sheet.width * 0.2, sheet.height / 2),
  );
  await tester.pump();
  await gesture.moveTo(
    sheet.topLeft +
        Offset(
          circle.center.dx,
          sheet.height + SynapseSpacing.sm + circle.center.dy,
        ),
  );
  await tester.pumpAndSettle();
  await gesture.up();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a release over Share sends the note and keeps it', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedOneNote(database);
    final sharer = RecordingNoteSharer();

    await pumpApp(tester, database, noteSharer: sharer);
    expect(cardFor(), findsOneWidget);

    await dragCardOnto(tester, cardFor(), NoteCardAction.share);

    expect(sharer.calls, hasLength(1));
    expect(sharer.calls.single.title, noteTitle);
    expect(sharer.calls.single.body, noteBody);

    expect(cardFor(), findsOneWidget);
    expect(find.text('Delete this note?'), findsNothing);
  });

  testWidgets('a dismissed sheet says nothing and removes nothing', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedOneNote(database);
    final sharer = RecordingNoteSharer()..answer = const NoteShareDismissed();

    await pumpApp(tester, database, noteSharer: sharer);
    await dragCardOnto(tester, cardFor(), NoteCardAction.share);

    expect(sharer.calls, hasLength(1));
    expect(cardFor(), findsOneWidget);

    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets(
    'a share that did not leave the app says so, and keeps the note',
    (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedOneNote(database);
      final sharer = RecordingNoteSharer()
        ..answer = const NoteShareFailed('It did not leave Synapse.');

      await pumpApp(tester, database, noteSharer: sharer);
      await dragCardOnto(tester, cardFor(), NoteCardAction.share);
      await tester.pump();

      expect(find.text('It did not leave Synapse.'), findsOneWidget);
      expect(cardFor(), findsOneWidget);
    },
  );

  testWidgets(
    'a release over Delete asks the same question the long press does',
    (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedOneNote(database);

      await pumpApp(tester, database, noteSharer: RecordingNoteSharer());
      await dragCardOnto(tester, cardFor(), NoteCardAction.delete);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Delete this note?'), findsOneWidget);
      expect(find.textContaining(noteTitle), findsWidgets);

      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(cardFor(), findsOneWidget);

      await dragCardOnto(tester, cardFor(), NoteCardAction.delete);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(cardFor(), findsNothing);
    },
  );
}
