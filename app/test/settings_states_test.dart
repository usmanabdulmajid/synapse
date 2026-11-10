library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/failure.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/secret_store.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/repositories.dart';
import 'package:synapse_app/injection.dart';
import 'package:synapse_app/main.dart';

import 'support/test_harness.dart';
import 'support/strings.dart';

class AlwaysFailingPendingChunks implements NoteRepository {
  const AlwaysFailingPendingChunks();

  @override
  Future<Result<List<Chunk>>> pendingChunks({int limit = 64}) async =>
      const Err(StorageFailure('the chunks table could not be read'));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> pumpSettings(
  WidgetTester tester,
  AppDatabase database, {
  NoteRepository? repository,
  String location = '/settings/answer',
  bool settle = true,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        secretStoreProvider.overrideWithValue(InMemorySecretStore()),
        isPublicDemoProvider.overrideWithValue(false),
        if (repository != null)
          noteRepositoryProvider.overrideWithValue(repository),
      ],
      child: SynapseApp(initialLocation: location),
    ),
  );
  if (!settle) return;
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

Finder apiKeyField() => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == 'API key',
);

void main() {
  testWidgets('loading: the first frame is a spinner, not an empty screen', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpSettings(tester, database, settle: false);
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(apiKeyField(), findsNothing);

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('empty: no key stored, and the page says so', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpSettings(tester, database);

    expect(tester.widget<TextField>(apiKeyField()).controller?.text, isEmpty);
    expect(find.textContaining('No key saved'), findsOneWidget);
    expect(find.textContaining('Key saved'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('empty: the indexing page says every passage is indexed', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpSettings(tester, database, location: '/settings/indexing');

    expect(find.textContaining('Every passage is indexed'), findsOneWidget);
    expect(find.textContaining('still to index'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets(
    'error: a port that always fails is shown, not "Checking…" forever',
    (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);

      await pumpSettings(
        tester,
        database,
        location: '/settings/indexing',
        repository: const AlwaysFailingPendingChunks(),
      );

      expect(
        find.text(englishStrings.errorStorage),
        findsOneWidget,
        reason: 'the error state is not reachable, so it does not exist',
      );
      expect(find.text('Checking index…'), findsNothing);
      expect(find.textContaining('Every passage is indexed'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    },
  );
}
