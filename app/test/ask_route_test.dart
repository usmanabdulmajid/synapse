library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:synapse_app/presentation/shell/home_screen.dart';
import 'package:synapse_app/presentation/editor/note_editor_screen.dart';
import 'package:synapse_app/core/result.dart';
import 'package:synapse_app/data/secret_store.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/domain/repositories.dart';
import 'package:synapse_app/injection.dart';
import 'package:synapse_app/main.dart';

import 'support/test_harness.dart';

class FixedLlm implements LlmProvider {
  FixedLlm(this.reply);

  final String reply;

  @override
  String get providerId => 'fixed';

  @override
  Future<bool> isConfigured() async => true;

  @override
  Stream<Result<String>> streamCompletion(String prompt) async* {
    yield Ok(reply);
  }
}

String locationOf(WidgetTester tester) {
  final anchor = find.byType(HomeScreen).evaluate().isNotEmpty
      ? find.byType(HomeScreen)
      : find.byType(NoteEditorScreen);
  return GoRouter.of(tester.element(anchor))
      .routerDelegate
      .currentConfiguration
      .last
      .matchedLocation;
}

void main() {
  testWidgets('asking at /ask produces an answer, and its citation opens the '
      'note at an address', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await repositoryOf(createTestContainer(database)).saveNote(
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
          secretStoreProvider.overrideWithValue(InMemorySecretStore()),
          isPublicDemoProvider.overrideWithValue(false),
          activeLlmProvider.overrideWith(
            (ref) async => FixedLlm('The key is under the flowerpot [1].'),
          ),
        ],
        child: const SynapseApp(initialLocation: '/ask'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(locationOf(tester), '/ask');

    await tester.enterText(
      find.byType(TextField).first,
      'Where is the spare key?',
    );
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(AnswerPanel), findsOneWidget);
    expect(
      find.textContaining('The key is under the flowerpot'),
      findsOneWidget,
    );
    expect(locationOf(tester), '/ask');

    await tester.tap(find.byType(AnswerSourceCard));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));

    final router = GoRouter.of(tester.element(find.byType(NoteEditorScreen)));
    expect(
      router.routerDelegate.currentConfiguration.last.matchedLocation,
      '/notes/house',
    );
    final address = router.routeInformationProvider.value.uri.toString();
    expect(address, startsWith('/notes/house?start='));
    expect(address, contains('end='));
    expect(find.byType(NoteEditorScreen), findsOneWidget);
  });
}
