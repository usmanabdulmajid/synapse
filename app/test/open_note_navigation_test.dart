import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/presentation/editor/note_editor_screen.dart';

import 'support/test_harness.dart';

void main() {
  testWidgets('tapping a note in the list opens the editor', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    final repository = repositoryOf(createTestContainer(database));
    await repository.saveNote(
      Note(
        id: 'probe',
        title: 'Probe note',
        body: 'The spare key is under the third flowerpot on the left.',
        updatedAt: DateTime(2026, 10, 3),
        createdAt: DateTime(2026, 10, 3),
      ),
    );

    await pumpApp(tester, database);
    expect(find.text('Probe note'), findsOneWidget);

    await tester.tap(find.text('Probe note'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(NoteEditorScreen), findsOneWidget);

    expect(
      find.descendant(
        of: find.byType(NoteEditorScreen),
        matching: find.text('Probe note'),
      ),
      findsOneWidget,
    );
  });
}
