import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recall_app/injection.dart';
import 'package:recall_app/main.dart';

import 'support/test_harness.dart';

void main() {
  testWidgets('the app boots into an empty notebook', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(database)],
        child: const RecallApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Recall'), findsOneWidget);
    expect(find.text('No notes yet'), findsOneWidget);
    expect(find.text('New note'), findsOneWidget);
  });
}
