library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/presentation/settings/settings_page.dart';
import 'package:synapse_app/presentation/settings/settings_screen.dart';

import 'support/test_harness.dart';

const double _bottomInset = 34;
const double _leftInset = 24;

void useNotchedPhone(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  tester.view.padding = const FakeViewPadding(
    left: _leftInset,
    bottom: _bottomInset,
  );
  addTearDown(tester.view.reset);
}

EdgeInsets scrollPaddingOf(WidgetTester tester, Finder ancestor) {
  final list = tester.widget<ListView>(
    find.descendant(of: ancestor, matching: find.byType(ListView)),
  );
  return list.padding! as EdgeInsets;
}

void main() {
  testWidgets('the overview clears the nav bar and the bottom inset', (
    tester,
  ) async {
    useNotchedPhone(tester);
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database, initialLocation: '/settings');

    final padding = scrollPaddingOf(tester, find.byType(SettingsScreen));

    expect(
      padding.bottom,
      _bottomInset +
          SynapseGlass.barHeight +
          SynapseGlass.gap * 2 +
          SynapseSpacing.xxl,
    );
    expect(padding.left, SynapseSpacing.lg + _leftInset);
    expect(padding.right, SynapseSpacing.lg);
  });

  testWidgets('a settings page ends above the home indicator', (tester) async {
    useNotchedPhone(tester);
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database, initialLocation: '/settings/privacy');

    final padding = scrollPaddingOf(tester, find.byType(SettingsPage));

    expect(padding.bottom, _bottomInset + SynapseSpacing.xxl);
    expect(padding.left, SynapseSpacing.lg + _leftInset);
    expect(padding.right, SynapseSpacing.lg);
  });
}
