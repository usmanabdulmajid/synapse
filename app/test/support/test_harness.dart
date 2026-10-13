library;

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/secret_store.dart';
import 'package:synapse_app/domain/repositories.dart';
import 'package:synapse_app/injection.dart';
import 'package:synapse_app/main.dart';
import 'package:synapse_app/presentation/destinations.dart';

AppDatabase createTestDatabase() => AppDatabase(NativeDatabase.memory());

ProviderContainer createTestContainer(AppDatabase database) {
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(database),

      secretStoreProvider.overrideWithValue(InMemorySecretStore()),

      isPublicDemoProvider.overrideWithValue(false),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

NoteRepository repositoryOf(ProviderContainer container) =>
    container.read(noteRepositoryProvider);

Future<void> pumpApp(
  WidgetTester tester,
  AppDatabase database, {
  String initialLocation = defaultLocation,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        secretStoreProvider.overrideWithValue(InMemorySecretStore()),

        isPublicDemoProvider.overrideWithValue(false),
      ],
      child: SynapseApp(initialLocation: initialLocation),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}
