library;

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recall_app/data/app_database.dart';
import 'package:recall_app/domain/repositories.dart';
import 'package:recall_app/injection.dart';

AppDatabase createTestDatabase() => AppDatabase(NativeDatabase.memory());

ProviderContainer createTestContainer(AppDatabase database) {
  final container = ProviderContainer(
    overrides: [appDatabaseProvider.overrideWithValue(database)],
  );
  addTearDown(container.dispose);
  return container;
}

NoteRepository repositoryOf(ProviderContainer container) =>
    container.read(noteRepositoryProvider);
