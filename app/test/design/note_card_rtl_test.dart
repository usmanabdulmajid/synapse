library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/l10n/l10n.dart';
import 'package:synapse_core/synapse_core.dart';

const double cardWidth = 360;

final Duration armHold =
    SynapseMotion.foldArm + const Duration(milliseconds: 40);

Widget hosted(Widget child, {required Locale locale}) => MaterialApp(
  theme: SynapseTheme.light,
  locale: locale,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  home: Scaffold(
    body: ListView(
      children: [
        SizedBox(
          width: cardWidth,
          child: Center(child: child),
        ),
      ],
    ),
  ),
);

NoteCard card({
  required String title,
  VoidCallback? onDelete,
  VoidCallback? onShare,
}) => NoteCard(
  key: const ValueKey<String>('probe-rtl'),
  title: title,
  preview: NotePreview.of(
    'Espresso tastes sour when the water is too cold and bitter when it is too '
    'hot. I settled on 93 degrees for the dark roast.',
  ),
  onDelete: onDelete,
  onShare: onShare,
);

Finder probeCard() => find.byKey(const ValueKey<String>('probe-rtl'));

Rect sheetRect(WidgetTester tester) => tester.getRect(
  find.descendant(of: probeCard(), matching: find.byKey(noteCardGestureKey)),
);

NoteCardPaperPainter painterOf(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(of: probeCard(), matching: find.byType(CustomPaint)).first,
  );
  return paint.painter! as NoteCardPaperPainter;
}

bool overlapsFold(Rect rect, List<Offset> removed) {
  final fold = Path()..addPolygon(removed, true);
  return fold.contains(rect.topLeft) ||
      fold.contains(rect.topRight) ||
      fold.contains(rect.bottomLeft) ||
      fold.contains(rect.bottomRight) ||
      fold.contains(rect.center);
}

Set<NoteCardAction> activeActions(WidgetTester tester) => {
  for (final action in NoteCardAction.values)
    if (tester
        .widget<NoteCardActionTarget>(find.byKey(noteCardActionKey(action)))
        .active)
      action,
};

Future<TestGesture> revealStrip(WidgetTester tester) async {
  final sheet = sheetRect(tester);
  final gesture = await tester.startGesture(sheet.center);
  await tester.pump(armHold);
  await gesture.moveTo(
    sheet.topLeft +
        Offset(
          sheet.width / 2,
          sheet.height + SynapseSpacing.sm + SynapseSizing.controlLg / 2,
        ),
  );
  await tester.pump();
  return gesture;
}

Offset drawnTarget(WidgetTester tester, NoteCardAction action) =>
    tester.getCenter(find.byKey(noteCardActionKey(action)));

void main() {
  testWidgets('an Arabic card rests its fold at the upper-left corner', (
    tester,
  ) async {
    await tester.pumpWidget(
      hosted(card(title: 'Coffee at home'), locale: const Locale('ar')),
    );
    await tester.pump();

    final fold = painterOf(tester).geometry.foldedCorner;
    final sheet = sheetRect(tester).size;

    expect(
      fold.dx,
      lessThan(sheet.width / 2),
      reason: 'the fold stayed at the English corner in a right-to-left card',
    );
    expect(fold.dy, lessThan(sheet.height / 2));
  });

  testWidgets('an Arabic title is not laid under the fold', (tester) async {
    const title = 'Coffee at home';
    await tester.pumpWidget(
      hosted(card(title: title), locale: const Locale('ar')),
    );
    await tester.pump();

    final sheet = sheetRect(tester);
    final titleRect = tester.getRect(find.text(title)).shift(-sheet.topLeft);

    expect(
      overlapsFold(titleRect, painterOf(tester).geometry.removedRegion),
      isFalse,
      reason: 'the title starts at the reading edge and the fold covers it',
    );
  });

  testWidgets('an English card keeps its fold at the upper-right corner', (
    tester,
  ) async {
    await tester.pumpWidget(
      hosted(card(title: 'Coffee at home'), locale: const Locale('en')),
    );
    await tester.pump();

    final fold = painterOf(tester).geometry.foldedCorner;
    final sheet = sheetRect(tester).size;

    expect(fold.dx, greaterThan(sheet.width / 2));
    expect(fold.dy, lessThan(sheet.height / 2));
  });

  testWidgets('a peel onto the drawn Delete target deletes in Arabic', (
    tester,
  ) async {
    var deletes = 0;
    var shares = 0;
    await tester.pumpWidget(
      hosted(
        card(
          title: 'Coffee at home',
          onDelete: () => deletes++,
          onShare: () => shares++,
        ),
        locale: const Locale('ar'),
      ),
    );
    await tester.pump();

    final gesture = await revealStrip(tester);
    await gesture.moveTo(drawnTarget(tester, NoteCardAction.delete));
    await tester.pump();

    expect(activeActions(tester), {NoteCardAction.delete});

    await gesture.up();
    await tester.pumpAndSettle();

    expect(deletes, 1);
    expect(shares, 0);
  });

  testWidgets('a peel onto the drawn Share target shares in Arabic', (
    tester,
  ) async {
    var deletes = 0;
    var shares = 0;
    await tester.pumpWidget(
      hosted(
        card(
          title: 'Coffee at home',
          onDelete: () => deletes++,
          onShare: () => shares++,
        ),
        locale: const Locale('ar'),
      ),
    );
    await tester.pump();

    final gesture = await revealStrip(tester);
    await gesture.moveTo(drawnTarget(tester, NoteCardAction.share));
    await tester.pump();

    expect(activeActions(tester), {NoteCardAction.share});

    await gesture.up();
    await tester.pumpAndSettle();

    expect(shares, 1);
    expect(deletes, 0);
  });
}
