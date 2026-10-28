library;

import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/secret_store.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/presentation/editor/note_editor_screen.dart';
import 'package:synapse_app/domain/repositories.dart';
import 'package:synapse_app/injection.dart';
import 'package:synapse_app/presentation/settings/appearance_providers.dart';
import 'package:synapse_app/presentation/settings/appearance_switcher.dart';

import 'support/nav_bar.dart' show locationOf, tapTab;
import 'support/note_body.dart' show bodyText, richBodyController, typeBody;
import 'support/test_harness.dart';

Future<void> pumpOverview(
  WidgetTester tester,
  AppDatabase database, {
  SecretStore? store,
  Brightness brightness = Brightness.light,
}) async {
  tester.view.physicalSize = const Size(390, 2400);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

  await pumpApp(
    tester,
    database,
    initialLocation: '/settings',
    secretStore: store,
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> pumpSectionAtLargeText(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 800);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = 2;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [secretStoreProvider.overrideWithValue(InMemorySecretStore())],
      child: MaterialApp(
        theme: SynapseTheme.light,
        home: const Scaffold(
          body: Padding(
            padding: EdgeInsets.all(SynapseSpacing.lg),
            child: AppearanceSection(),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

ThemeMode themeModeOf(WidgetTester tester) =>
    tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode ??
    ThemeMode.system;

Brightness brightnessOf(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(ThemeModeSwitcher))).brightness;

SynapseColors colorsOf(WidgetTester tester) =>
    tester.element(find.byType(ThemeModeSwitcher)).synapseColors;

Finder segmentOf(String label) => find
    .ancestor(of: find.text(label), matching: find.byType(AnimatedContainer))
    .first;

BoxDecoration decorationOf(WidgetTester tester, String label) =>
    tester.widget<AnimatedContainer>(segmentOf(label)).decoration
        as BoxDecoration;

Finder outlineOf() => find.descendant(
  of: find.byType(ThemeModeSwitcher),
  matching: find.byWidgetPredicate(
    (widget) =>
        widget is DecoratedBox &&
        widget.decoration is BoxDecoration &&
        (widget.decoration as BoxDecoration).border != null,
  ),
);

void expectSegment(
  WidgetTester tester,
  String label, {
  required bool selected,
  required BorderRadius radius,
}) {
  final colors = colorsOf(tester);
  final decoration = decorationOf(tester, label);
  expect(
    decoration.color,
    selected ? colors.primary : colors.surface,
    reason: '$label fill',
  );
  expect(decoration.borderRadius, radius, reason: '$label corners');
  expect(
    tester
        .getSemantics(find.bySemanticsLabel(label))
        .getSemanticsData()
        .flagsCollection
        .isSelected,
    selected ? Tristate.isTrue : Tristate.isFalse,
    reason: '$label selected state',
  );
}

final BorderRadius leftRadius = BorderRadius.horizontal(
  left: Radius.circular(SynapseRadius.xxl),
);
final BorderRadius rightRadius = BorderRadius.horizontal(
  right: Radius.circular(SynapseRadius.xxl),
);

void expectContinuousControl(WidgetTester tester) {
  final parent = tester.getRect(find.byType(ThemeModeSwitcher));
  final system = tester.getRect(segmentOf('System'));
  final light = tester.getRect(segmentOf('Light'));
  final dark = tester.getRect(segmentOf('Dark'));

  for (final (label, rect) in [
    ('System', system),
    ('Light', light),
    ('Dark', dark),
  ]) {
    expect(
      rect.width,
      closeTo(parent.width / 3, 0.01),
      reason: '$label is not exactly one third',
    );
    expect(rect.height, greaterThanOrEqualTo(44));
    expect(rect.top, closeTo(parent.top, 0.01), reason: '$label top gap');
    expect(
      rect.bottom,
      closeTo(parent.bottom, 0.01),
      reason: '$label bottom gap',
    );
  }
  expect(system.left, closeTo(parent.left, 0.01));
  expect(
    system.right,
    closeTo(light.left, 0.01),
    reason: 'there is a gap between System and Light',
  );
  expect(
    light.right,
    closeTo(dark.left, 0.01),
    reason: 'there is a gap between Light and Dark',
  );
  expect(dark.right, closeTo(parent.right, 0.01));

  expect(
    find.descendant(
      of: find.byType(ThemeModeSwitcher),
      matching: find.byType(AnimatedContainer),
    ),
    findsNWidgets(3),
  );
  expect(outlineOf(), findsOneWidget, reason: 'one parent outline only');

  final outline =
      tester.widget<DecoratedBox>(outlineOf()).decoration as BoxDecoration;
  final border = outline.border! as Border;
  final colors = colorsOf(tester);
  expect(border.top.color, colors.outlineHairline);
  expect(border.top.width, SynapseGlass.hairline);
  expect(outline.borderRadius, BorderRadius.circular(SynapseRadius.xxl));

  final clip = tester.widget<ClipRRect>(
    find
        .descendant(
          of: find.byType(ThemeModeSwitcher),
          matching: find.byType(ClipRRect),
        )
        .first,
  );
  expect(clip.borderRadius, BorderRadius.circular(SynapseRadius.xxl));
}

void main() {
  testWidgets('one continuous control with System selected by default', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpOverview(tester, database);

    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Choose how Synapse looks'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Appearance')).dy,
      lessThan(tester.getTopLeft(find.text('Answer generation')).dy),
      reason: 'Appearance belongs above the category rows',
    );

    expect(themeModeOf(tester), ThemeMode.system);
    expectSegment(tester, 'System', selected: true, radius: leftRadius);
    expectSegment(tester, 'Light', selected: false, radius: BorderRadius.zero);
    expectSegment(tester, 'Dark', selected: false, radius: rightRadius);
    expectContinuousControl(tester);
    handle.dispose();
  });

  testWidgets('Light fills the middle with straight internal edges', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final database = createTestDatabase();
    addTearDown(database.close);
    final store = InMemorySecretStore();

    await pumpOverview(
      tester,
      database,
      store: store,
      brightness: Brightness.dark,
    );

    await tester.tap(find.text('Light'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(themeModeOf(tester), ThemeMode.light);
    expect(brightnessOf(tester), Brightness.light);
    expectSegment(tester, 'System', selected: false, radius: leftRadius);
    expectSegment(tester, 'Light', selected: true, radius: BorderRadius.zero);
    expectSegment(tester, 'Dark', selected: false, radius: rightRadius);
    expectContinuousControl(tester);
    expect(await store.read(appearanceThemeStorageKey), 'light');
    handle.dispose();
  });

  testWidgets('Dark fills the right with only its outer corners rounded', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final database = createTestDatabase();
    addTearDown(database.close);
    final store = InMemorySecretStore();

    await pumpOverview(
      tester,
      database,
      store: store,
      brightness: Brightness.light,
    );

    await tester.tap(find.text('Dark'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(themeModeOf(tester), ThemeMode.dark);
    expect(brightnessOf(tester), Brightness.dark);
    expectSegment(tester, 'System', selected: false, radius: leftRadius);
    expectSegment(tester, 'Light', selected: false, radius: BorderRadius.zero);
    expectSegment(tester, 'Dark', selected: true, radius: rightRadius);
    expectContinuousControl(tester);
    expect(await store.read(appearanceThemeStorageKey), 'dark');
    handle.dispose();
  });

  testWidgets('System follows the platform and stays the selected option', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpOverview(tester, database, brightness: Brightness.light);
    expect(brightnessOf(tester), Brightness.light);
    expectSegment(tester, 'System', selected: true, radius: leftRadius);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(themeModeOf(tester), ThemeMode.system);
    expect(brightnessOf(tester), Brightness.dark);
    expectSegment(tester, 'System', selected: true, radius: leftRadius);
    expectSegment(tester, 'Light', selected: false, radius: BorderRadius.zero);
    expectSegment(tester, 'Dark', selected: false, radius: rightRadius);
    handle.dispose();
  });

  testWidgets('a saved mode is selected again on the next start', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final database = createTestDatabase();
    addTearDown(database.close);

    for (final (stored, mode, brightness, label, radius) in [
      ('light', ThemeMode.light, Brightness.light, 'Light', BorderRadius.zero),
      ('dark', ThemeMode.dark, Brightness.dark, 'Dark', rightRadius),
    ]) {
      await tester.pumpWidget(const SizedBox.shrink());

      final store = InMemorySecretStore();
      await store.write(appearanceThemeStorageKey, stored);

      await pumpOverview(
        tester,
        database,
        store: store,
        brightness: brightness == Brightness.light
            ? Brightness.dark
            : Brightness.light,
      );

      expect(themeModeOf(tester), mode);
      expect(brightnessOf(tester), brightness);
      expectSegment(tester, label, selected: true, radius: radius);
    }
    handle.dispose();
  });

  testWidgets('each segment is named, selected and tappable', (tester) async {
    final handle = tester.ensureSemantics();
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpOverview(tester, database);

    for (final label in ['System', 'Light', 'Dark']) {
      final node = find.bySemanticsLabel(label);
      expect(node, findsOneWidget, reason: '"$label" has no semantic name');
      final data = tester.getSemantics(node).getSemanticsData();
      expect(data.label, label);
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      expect(
        data.flagsCollection.isSelected,
        label == 'System' ? Tristate.isTrue : Tristate.isFalse,
      );
      expectMinimumTarget(tester, node);
    }

    final heading = tester.getSemantics(find.bySemanticsLabel('Appearance'));
    expect(heading.getSemanticsData().flagsCollection.isHeader, isTrue);
    handle.dispose();
  });

  testWidgets('the switcher and the app change on the same frame', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpOverview(tester, database);

    await tester.tap(find.text('Dark'));
    await tester.pump();

    expect(themeModeOf(tester), ThemeMode.dark);
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Dark'))
          .getSemanticsData()
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Light'))
          .getSemanticsData()
          .flagsCollection
          .isSelected,
      Tristate.isFalse,
    );

    await tester.pump(SynapseMotion.themeChange);
    expect(brightnessOf(tester), Brightness.dark);
    expectSegment(tester, 'Dark', selected: true, radius: rightRadius);
    handle.dispose();
  });

  testWidgets('rapid selections settle on the last one', (tester) async {
    final handle = tester.ensureSemantics();
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpOverview(tester, database);

    await tester.tap(find.text('Dark'));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.tap(find.text('Light'));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.tap(find.text('Dark'));

    await tester.pump(const Duration(milliseconds: 600));

    await tester.pump();
    await tester.pump(SynapseMotion.themeChange);
    expect(themeModeOf(tester), ThemeMode.dark);
    expect(brightnessOf(tester), Brightness.dark);
    expectSegment(tester, 'Dark', selected: true, radius: rightRadius);
    expectSegment(tester, 'Light', selected: false, radius: BorderRadius.zero);
    handle.dispose();
  });

  testWidgets('a theme choice survives navigating to another tab and back', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpOverview(tester, database);
    await tester.tap(find.text('Dark'));
    await tester.pump(SynapseMotion.themeChange);

    await tapTab(tester, 'Notes');
    await tester.pump(SynapseMotion.themeChange);
    expect(themeModeOf(tester), ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
      Brightness.dark,
    );

    await tapTab(tester, 'Settings');
    await tester.pump(SynapseMotion.themeChange);
    expect(brightnessOf(tester), Brightness.dark);
    expectSegment(tester, 'Dark', selected: true, radius: rightRadius);
    handle.dispose();
  });

  testWidgets('a theme change does not reset the open editor', (tester) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await repositoryOf(createTestContainer(database)).saveNote(
      Note(
        id: 'house',
        title: 'House',
        body: 'The spare key is under the third flowerpot.',
        updatedAt: DateTime(2026, 10, 3),
        createdAt: DateTime(2026, 10, 3),
      ),
    );

    await pumpApp(tester, database, initialLocation: '/notes/house');
    await typeBody(tester, 'The spare key is under the third flowerpot.');
    final controller = richBodyController(tester)!;
    controller.updateSelection(
      const TextSelection.collapsed(offset: 12),
      quill.ChangeSource.local,
    );
    await tester.pump();
    expect(locationOf(tester), '/notes/house');

    final container = ProviderScope.containerOf(
      tester.element(find.byType(NoteEditorScreen)),
      listen: false,
    );
    await container.read(themeModeProvider.notifier).select(ThemeMode.dark);
    await tester.pump();
    await tester.pump(SynapseMotion.themeChange);

    expect(find.byType(NoteEditorScreen), findsOneWidget);
    expect(locationOf(tester), '/notes/house');
    expect(bodyText(tester), 'The spare key is under the third flowerpot.');
    expect(controller.selection.start, 12);
    expect(controller.selection.isCollapsed, isTrue);
  });

  testWidgets('reduced motion removes the theme transition at runtime', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);

    await pumpOverview(tester, database);

    MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
    AnimatedContainer segment(String label) =>
        tester.widget<AnimatedContainer>(segmentOf(label));

    expect(app().themeAnimationDuration, SynapseMotion.themeChange);
    expect(app().themeAnimationCurve, Curves.easeInOut);
    expect(segment('System').duration, SynapseMotion.themeChange);

    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pump();

    expect(app().themeAnimationDuration, Duration.zero);
    expect(segment('System').duration, Duration.zero);
  });

  testWidgets('large text keeps three equal segments and no overflow', (
    tester,
  ) async {
    await pumpSectionAtLargeText(tester);

    expect(tester.takeException(), isNull);
    final parent = tester.getRect(find.byType(ThemeModeSwitcher));
    final heights = <double>[];
    for (final label in ['System', 'Light', 'Dark']) {
      final rect = tester.getRect(segmentOf(label));
      expect(rect.width, closeTo(parent.width / 3, 0.01));
      heights.add(rect.height);
    }
    expect(heights.toSet(), hasLength(1), reason: 'heights: $heights');
    expect(heights.first, greaterThanOrEqualTo(44));
  });
}

void expectMinimumTarget(WidgetTester tester, Finder control) {
  final size = tester.getSize(control);
  expect(size.width, greaterThanOrEqualTo(44));
  expect(size.height, greaterThanOrEqualTo(44));
}
