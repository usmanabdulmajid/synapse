library;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/presentation/editor/note_editing_toolbar.dart';
import 'package:synapse_app/presentation/editor/note_editor_screen.dart';
import 'package:synapse_app/presentation/notebook/note_tag_picker.dart';

import 'note_editor_keyboard_inset_test.dart' show usePhoneScreen;
import 'related_notes_screen_test.dart' show note, seedIndexed;
import 'note_editor_toolbar_test.dart' show focusAndRaiseKeyboard, toolbarKey;
import 'notes_flow_test.dart' show cardTitled, editorBodyField, seedNote;
import 'support/accessibility.dart';
import 'support/note_body.dart';
import 'support/test_harness.dart';

const String _body =
    'The spare key is under the third flowerpot.\n'
    '\n'
    'The boiler is serviced every autumn.';

Future<void> seedTagged(
  AppDatabase database,
  String id,
  List<String> names,
) async {
  await seedNote(database, id: id, title: 'Probe note', body: _body);
  await repositoryOf(createTestContainer(database)).setTagsOn(id, names);
}

Future<void> seedTaggedWithRelated(
  AppDatabase database,
  String id,
  List<String> names,
) async {
  await seedTagged(database, id, names);
  await seedIndexed(createTestContainer(database), [
    note('neighbour', 'Neighbour note', _body),
  ]);
}

Future<void> expectControl(
  WidgetTester tester,
  Finder control,
  String name, {
  bool reachable = true,
  Finder? touchArea,
}) async {
  expectAnnounced(tester, control, name);
  if (reachable) await expectFocusable(tester, control);
  final size = tester.getSize(touchArea ?? control);
  expect(
    size.width,
    greaterThanOrEqualTo(SynapseSizing.tapTargetMin),
    reason:
        '"$name" is ${size.width} wide, below the declared '
        '${SynapseSizing.tapTargetMin}',
  );
  expect(
    size.height,
    greaterThanOrEqualTo(SynapseSizing.tapTargetMin),
    reason:
        '"$name" is ${size.height} tall, below the declared '
        '${SynapseSizing.tapTargetMin}',
  );
}

List<SemanticsNode> semanticsNodes(WidgetTester tester) {
  SemanticsNode? root;
  for (final view in tester.binding.renderViews) {
    root = view.owner?.semanticsOwner?.rootSemanticsNode;
    if (root != null) break;
  }
  expect(root, isNotNull, reason: 'there is no semantics tree to read');
  final found = <SemanticsNode>[];
  void visit(SemanticsNode node) {
    found.add(node);
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(root!);
  return found;
}

void expectDisposed(ChangeNotifier notifier, String what) {
  expect(
    () => notifier.addListener(() {}),
    throwsA(isA<FlutterError>()),
    reason:
        '$what is still usable after the editor closed, so it was not disposed',
  );
}

void main() {
  group('every control the editor draws', () {
    testWidgets('is named, reachable and at least the declared target', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final semantics = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedTaggedWithRelated(database, 'probe', const ['kitchen', 'home']);

      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await tester.pumpAndSettle();

      await expectControl(
        tester,
        find.byTooltip('Close note'),
        'Close note',
        touchArea: find.ancestor(
          of: find.byTooltip('Close note'),
          matching: find.byType(IconButton),
        ),
      );
      await expectControl(
        tester,
        find.byTooltip('More note actions'),
        'More note actions',
        touchArea: find.ancestor(
          of: find.byTooltip('More note actions'),
          matching: find.byType(IconButton),
        ),
      );

      expect(find.text('2 tags'), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('2 tags'),
          matching: find.byType(TextButton),
        ),
        findsNothing,
        reason: 'the tag summary is a count, not an add control',
      );

      await expectControl(
        tester,
        find.byKey(seeRelatedNotesButton),
        'See related notes',
      );

      await focusAndRaiseKeyboard(tester);

      for (final name in const [
        'Bold',
        'Italic',
        'Code',
        'Heading',
        'Bulleted list',
        'Numbered list',
        'Checklist',
        'Image',
        'Tags',
      ]) {
        await expectControl(tester, toolbarKey(name), name, reachable: false);
      }

      await tester.ensureVisible(toolbarKey('Tags'));
      await tester.pumpAndSettle();
      await tester.tap(toolbarKey('Tags'));
      await tester.pumpAndSettle();
      expect(find.byType(NoteTagPickerSheet), findsOneWidget);
      await expectControl(
        tester,
        find.byTooltip('Close the tag picker'),
        'Close the tag picker',
      );
      await expectControl(
        tester,
        find.byTooltip('Remove #kitchen'),
        'Remove #kitchen',
      );
      await tester.tap(find.byTooltip('Close the tag picker'));
      await tester.pumpAndSettle();

      semantics.dispose();
    });

    testWidgets('the reading order within each region matches the page', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final semantics = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedTaggedWithRelated(database, 'probe', const ['kitchen']);

      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await tester.pumpAndSettle();

      final close = tester.getSemantics(find.byTooltip('Close note'));
      final overflow = tester.getSemantics(find.byTooltip('More note actions'));

      final tag = tester.getSemantics(find.text('1 tag'));
      final related = tester.getSemantics(find.byKey(seeRelatedNotesButton));

      final order = semanticsNodes(tester);
      int position(SemanticsNode node) =>
          order.indexWhere((candidate) => candidate.id == node.id);
      final closeAt = position(close);
      final overflowAt = position(overflow);
      final tagAt = position(tag);
      final relatedAt = position(related);
      expect(
        [closeAt, overflowAt, tagAt, relatedAt],
        isNot(contains(-1)),
        reason:
            'something drawn on the page is not in the semantics tree at all, '
            'so a reader cannot reach it: positions '
            '[$closeAt, $overflowAt, $tagAt, $relatedAt] in a tree of '
            '${order.length} tappable nodes',
      );

      expect(
        closeAt,
        lessThan(overflowAt),
        reason: 'the bar offers its close control after its overflow menu',
      );
      expect(
        tagAt,
        lessThan(relatedAt),
        reason:
            'the page offers the metadata row\'s count before `See related '
            'notes` below it',
      );

      expect(
        tagAt,
        lessThan(closeAt),
        reason:
            'measured: the page\'s controls precede the bar\'s in the traversal '
            '($tagAt < $closeAt); if that has changed, the sentence above this '
            'assertion is what needs updating',
      );

      semantics.dispose();
    });

    testWidgets('the indexing indicator is no longer drawn (ticket 0082)', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final semantics = tester.ensureSemantics();
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedTagged(database, 'probe', const ['kitchen']);

      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await tester.pumpAndSettle();

      expect(find.text('1 tag'), findsOneWidget);

      final indicator = find.byWidgetPredicate(
        (widget) =>
            widget is Tooltip &&
            (widget.message?.isNotEmpty ?? false) &&
            (widget.message!.contains('searchable by meaning') ||
                widget.message!.contains('awaiting embedding')),
      );
      expect(
        indicator,
        findsNothing,
        reason: 'the embedding-pipeline status is no longer surfaced here',
      );

      semantics.dispose();
    });
  });

  group('a large text scale', () {
    final Finder indicator = find.byWidgetPredicate(
      (widget) =>
          widget is Tooltip &&
              (widget.message?.contains('searchable by meaning') ?? false) ||
          widget is Tooltip &&
              (widget.message?.contains('awaiting embedding') ?? false),
    );

    testWidgets('at 2× the row does not overflow and the count is on screen', (
      tester,
    ) async {
      usePhoneScreen(tester);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final database = createTestDatabase();
      addTearDown(database.close);
      await seedTagged(database, 'probe', const ['kitchen', 'home']);

      await pumpApp(tester, database, initialLocation: '/notes/probe');
      await tester.pumpAndSettle();

      final overflow = tester.takeException();

      expect(find.byTooltip('Close note'), findsOneWidget);
      expect(
        tester.getSize(editorBodyField()).height,
        greaterThanOrEqualTo(SynapseSizing.tapTargetMin),
        reason:
            'the body is ${tester.getSize(editorBodyField()).height} tall at 2×; '
            'a reader who turned text up cannot hit it',
      );
      expect(
        find.text('2 tags'),
        findsOneWidget,
        reason: 'the tag summary still says how many tags there are at 2×',
      );

      expect(
        find.textContaining(RegExp(r'^\d+ images?$')),
        findsNothing,
        reason: 'the image count is gone at every scale, 2× included',
      );
      expect(
        indicator,
        findsNothing,
        reason: 'the embedding-pipeline status is no longer surfaced at 2×',
      );

      expect(
        overflow,
        isNull,
        reason:
            'the metadata row overflowed at 2×: $overflow. Its one remaining '
            'child fits on the line by a wide margin',
      );

      final countRect = tester.getRect(find.text('2 tags'));
      final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
      expect(
        countRect.left,
        greaterThanOrEqualTo(0),
        reason: 'the count starts at ${countRect.left}, off the left',
      );
      expect(
        countRect.right,
        lessThanOrEqualTo(screen.width),
        reason:
            'the count ends at ${countRect.right} on a '
            '${screen.width}-pixel screen: it is drawn, but not anywhere a '
            'reader can reach it',
      );
      expect(
        countRect.top,
        greaterThanOrEqualTo(0),
        reason: 'the count starts at ${countRect.top}, off the top',
      );
      expect(
        countRect.bottom,
        lessThanOrEqualTo(screen.height),
        reason:
            'the count ends at ${countRect.bottom} on a '
            '${screen.height}-pixel screen',
      );
    });

    testWidgets(
      'at 3.2× the row does not overflow and the count is on screen',
      (tester) async {
        usePhoneScreen(tester);

        tester.platformDispatcher.textScaleFactorTestValue = 3.2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        final database = createTestDatabase();
        addTearDown(database.close);
        await seedTagged(database, 'probe', const ['kitchen', 'home']);

        await pumpApp(tester, database, initialLocation: '/notes/probe');
        await tester.pumpAndSettle();

        final overflow = tester.takeException();
        expect(
          overflow,
          isNull,
          reason: 'the row overflowed at 3.2×: $overflow',
        );
        expect(find.text('2 tags'), findsOneWidget);
        expect(indicator, findsNothing);

        final count = find.text('2 tags');
        expect(
          find.ancestor(of: count, matching: find.byKey(noteEditorBottomStrip)),
          findsOneWidget,
          reason: 'the count at 3.2× is not in the editor\'s bottom strip',
        );
        await tester.pumpAndSettle();

        final countRect = tester.getRect(count);
        final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
        expect(
          countRect.left,
          greaterThanOrEqualTo(0),
          reason: 'the count starts at ${countRect.left}, off the left',
        );
        expect(
          countRect.right,
          lessThanOrEqualTo(screen.width),
          reason:
              'the count ends at ${countRect.right} on a '
              '${screen.width}-pixel screen, so the row did not keep it on it',
        );
        expect(
          countRect.top,
          greaterThanOrEqualTo(0),
          reason: 'the count starts at ${countRect.top}, off the top',
        );
        expect(
          countRect.bottom,
          lessThanOrEqualTo(screen.height),
          reason:
              'the count ends at ${countRect.bottom} on a '
              '${screen.height}-pixel screen',
        );
      },
    );
  });

  group('open and close', () {
    testWidgets('three cycles dispose the body, its document and its focus', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedTagged(database, 'probe', const ['kitchen']);

      await pumpApp(tester, database);
      await tester.pumpAndSettle();

      for (var cycle = 1; cycle <= 3; cycle++) {
        await tester.tap(cardTitled('Probe note'));
        await tester.pumpAndSettle();

        final controller = richBodyController(tester);
        final focusNode = richBodyEditor(tester)?.focusNode;
        expect(
          controller,
          isNotNull,
          reason:
              'cycle $cycle: the body is not the rich editor, so there is '
              'nothing to assert disposal about',
        );
        expect(focusNode, isNotNull, reason: 'cycle $cycle: no focus node');

        await typeBody(tester, 'x');
        expect(
          controller!.document.hasUndo,
          isTrue,
          reason:
              'cycle $cycle: the edited document has no undo entry, so a closed '
              'document could not be told from an open one',
        );

        await tester.tap(find.byTooltip('Close note'));
        await tester.pumpAndSettle();

        expect(
          find.byType(NoteEditorScreen, skipOffstage: false),
          findsNothing,
          reason:
              'cycle $cycle: an editor mount survives the close, offstage or '
              'not — the route is retained rather than disposed',
        );
        expect(
          find.byKey(noteEditingToolbar),
          findsNothing,
          reason:
              'cycle $cycle: the editing toolbar is still in the tree after the '
              'editor closed',
        );
        expect(
          controller.document.hasUndo,
          isFalse,
          reason:
              'cycle $cycle: the document still has its undo history, so '
              '`QuillController.dispose()` — which closes the document — never '
              'ran',
        );
        expectDisposed(focusNode!, 'cycle $cycle: the body focus node');
      }
    });
  });
}
