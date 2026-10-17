@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/main.dart';
import 'package:synapse_app/presentation/notebook/related_notes_region.dart';

import 'related_notes_screen_test.dart'
    show
        distantId,
        distantTitle,
        duplicateId,
        duplicateTitle,
        note,
        readBody,
        readId,
        readTitle,
        relatedBody,
        relatedId,
        relatedTitle,
        seedIndexed;
import 'support/golden_support.dart';
import 'support/test_harness.dart';

const double _phoneWidth = 390;
const double _phoneHeight = 780;

void useGoldenPhone(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(_phoneWidth, _phoneHeight);
  addTearDown(tester.view.reset);
}

Finder theScreen() => find.byType(SynapseApp);

Future<void> openRelated(
  WidgetTester tester,
  AppDatabase database,
  String id,
) async {
  await pumpApp(tester, database, initialLocation: '/notes/$id/related');
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    ensureGoldenDirectory();
    await loadTestFonts();
  });

  testWidgets('the screen populated: the related cards under the bar', (
    tester,
  ) async {
    useGoldenPhone(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    final container = createTestContainer(database);
    await seedIndexed(container, [
      note(readId, readTitle, readBody),
      note(relatedId, relatedTitle, relatedBody),
      note(duplicateId, duplicateTitle, readBody),
    ]);

    await openRelated(tester, database, readId);

    expect(find.text(duplicateTitle), findsOneWidget);
    expect(find.text(relatedTitle), findsOneWidget);
    expect(find.text(nearDuplicateLabel), findsOneWidget);
    expect(
      find.text('Nothing else in your notebook is close to this note yet.'),
      findsNothing,
    );

    await expectLater(
      theScreen(),
      matchesGoldenFile('goldens/related_notes_populated_light.png'),
    );
  });

  testWidgets('the screen empty: the notice, and no card', (tester) async {
    useGoldenPhone(tester);
    final database = createTestDatabase();
    addTearDown(database.close);
    final container = createTestContainer(database);
    await seedIndexed(container, [
      note(readId, readTitle, readBody),
      note(distantId, distantTitle, 'Quarterly taxes are due in April.'),
    ]);

    await openRelated(tester, database, readId);

    expect(
      find.text('Nothing else in your notebook is close to this note yet.'),
      findsOneWidget,
    );
    expect(find.byType(NoteCard), findsNothing);

    await expectLater(
      theScreen(),
      matchesGoldenFile('goldens/related_notes_empty_light.png'),
    );
  });
}
