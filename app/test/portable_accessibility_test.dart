library;

import 'dart:ui' show CheckedState;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/indexer.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/notebook_file_store.dart';
import 'package:synapse_app/presentation/notebook/indexing_providers.dart';
import 'package:synapse_app/presentation/settings/settings_rows.dart';
import 'package:synapse_core/synapse_core.dart';

import 'support/file_store_fake.dart';
import 'support/strings.dart';
import 'support/test_harness.dart';

const double minimumTarget = 44;

final String conflictBoxLabel = englishStrings.settingsReplaceConflict(
  'Tasting notes',
);

String fileWithAConflict() => writeNotebookExport(
  NotebookExport(
    exportedAt: DateTime.utc(2026, 2, 1),
    notes: [
      PortableNote(
        id: 'n-1',
        title: 'Tasting notes',
        body: 'What they wrote.',
        updatedAt: DateTime.utc(2026, 1, 3),
      ),
      PortableNote(
        id: 'n-2',
        title: 'Brand new',
        body: 'Something new.',
        updatedAt: DateTime.utc(2026, 1, 4),
      ),
    ],
  ),
);

void expectAnnounced(WidgetTester tester, Finder control, String name) {
  final data = tester.getSemantics(control).getSemanticsData();
  final announced = data.label.isNotEmpty ? data.label : data.tooltip;
  expect(
    announced,
    name,
    reason: 'the control is announced as "$announced" rather than "$name"',
  );
  expect(
    data.hasAction(SemanticsAction.tap),
    isTrue,
    reason: '"$name" carries no tap action, so it is not operable',
  );
}

void expectRowAnnounced(WidgetTester tester, String title) {
  final row = find.widgetWithText(SettingsRow, title);
  expect(row, findsOneWidget, reason: '"$title" is not on the page');
  final data = tester.getSemantics(row).getSemanticsData();
  expect(
    data.label,
    startsWith(title),
    reason: 'the row is announced as "${data.label}", not "$title…"',
  );
  expect(
    data.hasAction(SemanticsAction.tap),
    isTrue,
    reason: '"$title" carries no tap action, so it is not operable',
  );
  expectMinimumTarget(tester, row);
}

void expectMinimumTarget(WidgetTester tester, Finder control) {
  final size = tester.getSize(control);
  expect(
    size.height,
    greaterThanOrEqualTo(minimumTarget),
    reason: 'the control is ${size.height} tall, below $minimumTarget',
  );
}

void main() {
  testWidgets('the export and import controls are named and large enough', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final database = createTestDatabase();
    addTearDown(database.close);

    tester.view.physicalSize = const Size(800, 3600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await repositoryOf(createTestContainer(database)).saveNote(
      Note(
        id: 'n-1',
        title: 'Tasting notes',
        body: 'What I wrote.',
        updatedAt: DateTime.utc(2026, 1, 1),
      ),
    );

    final files = FakeNotebookFileStore(
      read: FileChosen(
        name: 'restore.synapse.md',
        contents: fileWithAConflict(),
      ),
    );
    await pumpApp(
      tester,
      database,
      initialLocation: '/settings/data',
      fileStore: files,
    );

    for (final label in ['Export notebook', 'Choose a file to import']) {
      expectRowAnnounced(tester, label);
    }

    await tester.tap(
      find.widgetWithText(SettingsRow, 'Choose a file to import'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    final tile = find.byType(CheckboxListTile);
    expect(tile, findsOneWidget);
    expectMinimumTarget(tester, tile);
    expect(
      tester.getSemantics(tile).getSemanticsData().label,
      contains(conflictBoxLabel),
      reason: 'the choice names the note it would replace',
    );
    expect(
      find.descendant(of: tile, matching: find.byType(Checkbox)),
      findsOneWidget,
    );

    expect(
      tester.getSemantics(tile).getSemanticsData().flagsCollection.isChecked,
      CheckedState.isFalse,
      reason: 'the safe default is to keep the note already in the notebook',
    );
    await tester.tap(tile);
    await tester.pump();
    expect(
      tester.getSemantics(tile).getSemanticsData().flagsCollection.isChecked,
      CheckedState.isTrue,
    );

    final confirm = find.widgetWithText(FilledButton, 'Import 2 notes');
    expectAnnounced(tester, confirm, 'Import 2 notes');
    expectMinimumTarget(tester, confirm);

    final cancel = find.widgetWithText(TextButton, 'Cancel');
    expectAnnounced(tester, cancel, 'Cancel');
    expectMinimumTarget(tester, cancel);

    handle.dispose();
  });

  testWidgets('an import asks for the notes it wrote to be indexed', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final database = createTestDatabase();
    addTearDown(database.close);

    final indexer = _CountingNoteIndexer(
      repository: repositoryOf(createTestContainer(database)),
      embedder: LocalHashEmbeddingProvider(),
    );

    tester.view.physicalSize = const Size(800, 3600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final files = FakeNotebookFileStore(
      read: FileChosen(
        name: 'restore.synapse.md',
        contents: writeNotebookExport(
          NotebookExport(
            notes: [
              PortableNote(
                id: 'n-9',
                title: 'Imported',
                body: 'A note that was not here before.',
                updatedAt: DateTime.utc(2026, 1, 5),
              ),
            ],
          ),
        ),
      ),
    );
    await pumpApp(
      tester,
      database,
      initialLocation: '/settings/data',
      fileStore: files,
      indexer: BackgroundIndexer(indexer),
    );

    await tester.tap(
      find.widgetWithText(SettingsRow, 'Choose a file to import'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.widgetWithText(FilledButton, 'Import 1 note'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(indexer.calls, 1);

    handle.dispose();
  });
}

class _CountingNoteIndexer extends NoteIndexer {
  _CountingNoteIndexer({required super.repository, required super.embedder});

  int calls = 0;

  @override
  Future<Result<IndexSummary>> indexPending({int batchSize = 32}) async {
    calls++;
    return const Ok(IndexSummary(embedded: 0, remaining: 0, batches: 0));
  }
}
