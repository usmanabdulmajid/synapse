@Tags(['golden'])
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/repositories.dart';
import 'package:synapse_app/injection.dart';
import 'package:synapse_app/presentation/ask/ask_screen.dart';
import 'package:synapse_core/synapse_core.dart';

import 'support/test_harness.dart';

class GoldenLlm implements LlmProvider {
  GoldenLlm(this.reply);

  final String reply;

  @override
  String get providerId => 'golden';

  @override
  Future<bool> isConfigured() async => true;

  @override
  Stream<Result<String>> streamCompletion(String prompt) async* {
    yield Ok(reply);
  }
}

void ensureGoldenDirectory() {
  final previous = goldenFileComparator;
  goldenFileComparator = _DirectoryCreatingComparator(previous);
}

class _DirectoryCreatingComparator implements GoldenFileComparator {
  _DirectoryCreatingComparator(this._inner);

  final GoldenFileComparator _inner;

  @override
  Future<bool> compare(Uint8List bytes, Uri golden) =>
      _inner.compare(bytes, golden);

  @override
  Future<void> update(Uri golden, Uint8List bytes) async {
    final file = _inner.getTestUri(golden, null);
    await Directory(file.resolve('.').toFilePath()).create(recursive: true);
    await _inner.update(golden, bytes);
  }

  @override
  Uri getTestUri(Uri key, int? version) => _inner.getTestUri(key, version);
}

Future<void> loadTestFonts() async {
  final text = FontLoader('Roboto')
    ..addFont(rootBundle.load('test/fonts/Roboto-Regular.ttf'))
    ..addFont(rootBundle.load('test/fonts/Roboto-Medium.ttf'));
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('test/fonts/MaterialIcons-Regular.otf'));
  await Future.wait([text.load(), icons.load()]);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    ensureGoldenDirectory();
    await loadTestFonts();
  });

  Future<void> pumpAnswer(
    WidgetTester tester, {
    required AppDatabase database,
    required String reply,
    String question = 'Where is the spare key?',
  }) async {
    final repository = repositoryOf(createTestContainer(database));
    await repository.saveNote(
      Note(
        id: 'house',
        title: 'Move-in day',
        body:
            'Front door code is 4417. The spare key is under the third '
            'flowerpot on the left, behind the lavender.',
        updatedAt: DateTime(2026, 10, 3),
        createdAt: DateTime(2026, 10, 3),
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          activeLlmProvider.overrideWith((ref) async => GoldenLlm(reply)),
        ],
        child: MaterialApp(
          home: const Scaffold(
            body: SizedBox(width: 420, height: 720, child: AskScreen()),
          ),
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF3A5BA0),
            ),
            useMaterial3: true,
            fontFamily: 'Roboto',
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.enterText(find.byType(TextField).first, question);
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('cited answer with a source card', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpAnswer(
      tester,
      database: database,
      reply: 'The spare key is under the flowerpot [1].',
    );

    await expectLater(
      find.byType(AskScreen),
      matchesGoldenFile('goldens/answer_cited.png'),
    );
  });

  testWidgets('uncited answer is marked untraceable', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpAnswer(
      tester,
      database: database,
      reply: 'The key is somewhere in the house, I think.',
    );

    await expectLater(
      find.byType(AskScreen),
      matchesGoldenFile('goldens/answer_uncited.png'),
    );
  });

  testWidgets('ungrounded answer is flagged, not shown as sourced', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpAnswer(
      tester,
      database: database,
      reply: 'The key is in the shed [7].',
    );

    await expectLater(
      find.byType(AskScreen),
      matchesGoldenFile('goldens/answer_ungrounded.png'),
    );
  });

  testWidgets('refusal is presented as an answer, not an error', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpAnswer(
      tester,
      database: database,
      reply: notInNotesSentinel,
      question: 'What is my wifi password?',
    );

    await expectLater(
      find.byType(AskScreen),
      matchesGoldenFile('goldens/answer_not_in_notes.png'),
    );
  });
}
