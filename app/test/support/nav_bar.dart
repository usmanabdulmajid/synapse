library;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/presentation/editor/note_editor_screen.dart';
import 'package:synapse_app/presentation/shell/home_screen.dart';

Finder navBar() => find.byType(GlassNavBar);

Finder navDestination(String label) => find.byWidgetPredicate(
  (widget) =>
      widget is Semantics &&
      widget.properties.label == label &&
      widget.properties.selected != null,
);

Finder navAddButton() => find.byTooltip(addButtonTooltip);

const String addButtonTooltip = 'Add note';

SemanticsData navDestinationData(WidgetTester tester, String label) =>
    tester.getSemantics(navDestination(label)).getSemanticsData();

String tabLocation(String label) => switch (label) {
  'Notes' => '/notes',
  'Ask' => '/ask',
  'Settings' => '/settings',
  _ => throw ArgumentError.value(label, 'label', 'not a shell destination'),
};

Future<void> tapTab(WidgetTester tester, String label) async {
  await tester.tap(navDestination(label));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> tapNavDestination(WidgetTester tester, Finder destination) async {
  await tester.tap(destination);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

String locationOf(WidgetTester tester) {
  final anchor = find.byType(HomeScreen).evaluate().isNotEmpty
      ? find.byType(HomeScreen)
      : find.byType(NoteEditorScreen).evaluate().isNotEmpty
      ? find.byType(NoteEditorScreen)
      : find.byType(Scaffold);
  return GoRouter.of(tester.element(anchor))
      .routerDelegate
      .currentConfiguration
      .last
      .matchedLocation;
}
