library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/presentation/editor/note_editor_screen.dart';
import 'package:synapse_app/presentation/notebook/save_failure_notice.dart';

import 'notes_flow_test.dart'
    show
        closeEditor,
        editorTitleField,
        locationOf,
        repositoryFor,
        seedNote,
        settleSave;
import 'notes_states_test.dart' show AlwaysFailingRepository;
import 'support/note_body.dart';
import 'support/test_harness.dart';

const String _typed = 'THIS WAS TYPED AND THE WRITE FAILED.';

const String _noteFailureMessage =
    'Your note could not be saved. Your text is still here — try again.';

Future<AlwaysFailingRepository> _pumpWithAFailingWrite(
  WidgetTester tester,
  AppDatabase database, {
  bool fail = true,
}) async {
  final repository = AlwaysFailingRepository(
    reads: repositoryFor(database),
    failSaves: fail,
  );
  await pumpApp(
    tester,
    database,
    initialLocation: '/notes/probe',
    repository: repository,
  );

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  return repository;
}

Finder _noteSaveNotice() => find.byKey(saveStatusNotice);

String? _noteSaveMessage(WidgetTester tester) {
  final text = find.descendant(
    of: _noteSaveNotice(),
    matching: find.byType(Text),
  );
  if (text.evaluate().isEmpty) return null;
  return tester.widget<Text>(text).data;
}

bool _noteSaveFailed(WidgetTester tester) => find
    .descendant(
      of: _noteSaveNotice(),
      matching: find.byIcon(LucideIcons.circle_alert),
    )
    .evaluate()
    .isNotEmpty;

bool _noteSaveSucceeded(WidgetTester tester) => find
    .descendant(
      of: _noteSaveNotice(),
      matching: find.byIcon(LucideIcons.circle_check),
    )
    .evaluate()
    .isNotEmpty;

InlineNotice? _listSaveNotice(WidgetTester tester) {
  final finder = find.byKey(saveFailureNotice);
  if (finder.evaluate().isEmpty) return null;
  return tester.widget<InlineNotice>(finder);
}

Future<void> _typeTitle(WidgetTester tester, String title) async {
  await tester.enterText(editorTitleField(), title);
  await tester.pump();
}

Future<void> _settleTheLeave(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await settleSave(tester);
}

void main() {
  testWidgets('a debounced save that fails says so, with the text still in the '
      'field', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(
      database,
      id: 'probe',
      title: 'Probe note',
      body: 'The original body.',
    );

    await _pumpWithAFailingWrite(tester, database);
    expect(find.byType(NoteEditorScreen), findsOneWidget);

    await typeBody(tester, _typed);

    await settleSave(tester);

    expect(
      _noteSaveMessage(tester),
      _noteFailureMessage,
      reason: 'a failed write must not be silent',
    );
    expect(_noteSaveFailed(tester), isTrue);

    expect(bodyText(tester), contains(_typed));

    final stored = (await repositoryFor(database).getNote('probe'))
        .valueOrNull!;
    expect(stored.body, 'The original body.');
  });

  testWidgets('the debounced save clears a failure when the next write '
      'succeeds', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(
      database,
      id: 'probe',
      title: 'Probe note',
      body: 'The original body.',
    );

    final repository = await _pumpWithAFailingWrite(tester, database);
    await typeBody(tester, _typed);
    await settleSave(tester);
    expect(_noteSaveFailed(tester), isTrue);

    repository.failSaves = false;
    await typeBody(tester, '$_typed AND THEN STORAGE CAME BACK.');
    await settleSave(tester);

    expect(_noteSaveMessage(tester), isNotNull);
    expect(
      _noteSaveSucceeded(tester),
      isTrue,
      reason: 'the failure must not outlive the write that answered it',
    );
    expect(
      (await repositoryFor(database).getNote('probe')).valueOrNull!.body,
      contains('STORAGE CAME BACK'),
    );
  });

  testWidgets('the close control stays and reports rather than leaving '
      'silently', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(
      database,
      id: 'probe',
      title: 'Probe note',
      body: 'The original body.',
    );

    await _pumpWithAFailingWrite(tester, database);
    await typeBody(tester, _typed);
    await tester.pump(const Duration(milliseconds: 100));

    await closeEditor(tester);

    expect(
      locationOf(tester),
      '/notes/probe',
      reason: 'a failed write must not cost the reader their page',
    );
    expect(find.byType(NoteEditorScreen), findsOneWidget);
    expect(_noteSaveMessage(tester), _noteFailureMessage);
    expect(_noteSaveFailed(tester), isTrue);
    expect(bodyText(tester), contains(_typed));
  });

  testWidgets('a failure during the leave-time flush reaches the list the '
      'reader lands on', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(
      database,
      id: 'probe',
      title: 'Probe note',
      body: 'The original body.',
    );

    await _pumpWithAFailingWrite(tester, database);
    await typeBody(tester, _typed);

    await tester.pump(const Duration(milliseconds: 100));

    await tester.binding.handlePopRoute();
    await _settleTheLeave(tester);

    expect(find.byType(NoteEditorScreen), findsNothing);
    expect(locationOf(tester), '/notes');
    final notice = _listSaveNotice(tester);
    expect(
      notice,
      isNotNull,
      reason:
          'a write that failed after the page went must reach the page the '
          'reader is on',
    );
    expect(notice!.tone, NoticeTone.error);

    final stored = (await repositoryFor(database).getNote('probe'))
        .valueOrNull!;
    expect(stored.body, 'The original body.');
  });

  testWidgets('the three states are distinguished: nothing to save, saved, '
      'failed', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(
      database,
      id: 'probe',
      title: 'Probe note',
      body: 'The original body.',
    );

    final repository = await _pumpWithAFailingWrite(tester, database);
    expect(repository.saveAttempts, 0);

    await settleSave(tester);
    expect(
      repository.saveAttempts,
      0,
      reason: 'the unchanged guard must still suppress a pointless write',
    );
    expect(
      _noteSaveMessage(tester),
      isNull,
      reason: 'nothing was attempted, so there is nothing to report',
    );

    await typeBody(tester, _typed);
    await settleSave(tester);
    expect(repository.saveAttempts, 1);
    expect(_noteSaveFailed(tester), isTrue);
    expect(_noteSaveMessage(tester), _noteFailureMessage);

    repository.failSaves = false;
    await typeBody(tester, '$_typed AND THEN IT WORKED.');
    await settleSave(tester);

    expect(repository.saveAttempts, 2, reason: 'the retry must write');
    expect(_noteSaveMessage(tester), isNotNull);
    expect(_noteSaveSucceeded(tester), isTrue);
    expect(
      _noteSaveMessage(tester),
      isNot(_noteFailureMessage),
      reason:
          'a write that happened must not be described as the one that '
          'failed',
    );
    expect(
      (await repositoryFor(database).getNote('probe')).valueOrNull!.body,
      contains('AND THEN IT WORKED.'),
    );
  });

  testWidgets('a failed save is recoverable: the text stays and the next write '
      'clears the notice', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await seedNote(
      database,
      id: 'probe',
      title: 'Probe note',
      body: 'The original body.',
    );

    final repository = await _pumpWithAFailingWrite(tester, database);
    await typeBody(tester, _typed);
    await settleSave(tester);
    expect(_noteSaveMessage(tester), isNotNull);

    expect(bodyText(tester), contains(_typed));

    repository.failSaves = false;
    await closeEditor(tester);
    await settleSave(tester);

    expect(locationOf(tester), '/notes');
    expect(
      (await repositoryFor(database).getNote('probe')).valueOrNull!.body,
      contains(_typed),
      reason: 'the second attempt must store what the first could not',
    );
  });

  testWidgets('a write that succeeds as the page is left clears the list\'s '
      'earlier failure', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    const storedBody = 'Stored body, untouched by the failure.';
    await seedNote(database, id: 'probe', title: '', body: storedBody);

    final repository = await _pumpWithAFailingWrite(tester, database);

    await _typeTitle(tester, 'Probe note');
    await settleSave(tester);
    expect(repository.saveAttempts, 1, reason: 'the title write was attempted');
    expect(
      (await repositoryFor(database).getNote('probe')).valueOrNull!.title,
      '',
      reason: 'and it failed, so the stored title is untouched',
    );

    await typeBody(tester, _typed);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.binding.handlePopRoute();
    await _settleTheLeave(tester);
    expect(_listSaveNotice(tester), isNotNull);
    expect(
      (await repositoryFor(database).getNote('probe')).valueOrNull!.body,
      storedBody,
      reason: 'the edit this notice is about must genuinely not be stored',
    );

    await tester.tap(
      find
          .ancestor(of: find.text(storedBody), matching: find.byType(NoteCard))
          .first,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(NoteEditorScreen), findsOneWidget);

    repository.failSaves = false;
    await _typeTitle(tester, 'Probe note');
    await closeEditor(tester);
    await settleSave(tester);

    expect(locationOf(tester), '/notes');
    expect(
      _listSaveNotice(tester),
      isNull,
      reason: 'a later successful save must clear the failure it answered',
    );
    expect(
      (await repositoryFor(database).getNote('probe')).valueOrNull!.title,
      'Probe note',
      reason: 'the retry must store what the failed attempt could not',
    );
  });

  testWidgets(
    'the last write\'s status sits in the app bar, beside the overflow',
    (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'The original body.',
      );

      await _pumpWithAFailingWrite(tester, database);
      final overflow = find.byTooltip('More note actions');
      final overflowBefore = tester.getRect(overflow);

      await typeBody(tester, _typed);
      await settleSave(tester);

      final notice = _noteSaveNotice();
      expect(notice, findsOneWidget);
      expect(
        find.ancestor(of: notice, matching: find.byType(AppBar)),
        findsOneWidget,
        reason: 'the status is not in the app bar',
      );
      final noticeRect = tester.getRect(notice);
      final overflowRect = tester.getRect(overflow);
      expect(
        noticeRect.right,
        lessThanOrEqualTo(overflowRect.left),
        reason: 'the status runs into the overflow control',
      );
      expect(
        noticeRect.top,
        lessThan(overflowRect.bottom),
        reason: 'the status and the overflow are not on the same bar row',
      );

      expect(
        overflowRect,
        overflowBefore,
        reason: 'the overflow moved when the status arrived',
      );
    },
  );

  testWidgets(
    'a failed read-mode flush is reported in the app bar, not swallowed',
    (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedNote(
        database,
        id: 'probe',
        title: 'Probe note',
        body: 'The original body.',
      );

      await _pumpWithAFailingWrite(tester, database);
      await typeBody(tester, _typed);
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.byTooltip('More note actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Read note'));
      await tester.pumpAndSettle();

      expect(_noteSaveFailed(tester), isTrue);
      expect(_noteSaveMessage(tester), _noteFailureMessage);

      await tester.tap(find.byTooltip('More note actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit note'));
      await tester.pumpAndSettle();

      expect(_noteSaveMessage(tester), _noteFailureMessage);
      expect(_noteSaveFailed(tester), isTrue);
      expect(bodyText(tester), contains(_typed));
    },
  );
}
