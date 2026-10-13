library;

import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

typedef _Scope = String;

void main() {
  Widget host({
    required List<ScopeOption<_Scope>> options,
    required ScopeOption<_Scope> selected,
    ValueChanged<ScopeOption<_Scope>>? onSelected,
  }) {
    return MaterialApp(
      theme: SynapseTheme.light,
      home: Scaffold(
        body: ScopeControl<_Scope>(
          options: options,
          selected: selected,
          onSelected: onSelected ?? (_) {},
        ),
      ),
    );
  }

  const all = ScopeOption<_Scope>(label: 'All notes', scope: 'all');
  const work = ScopeOption<_Scope>(label: 'Work', scope: 'notebook:work');
  const tea = ScopeOption<_Scope>(label: '#tea', scope: 'tag:tea');
  const options = [all, work, tea];

  testWidgets('every option is announced by its visible name', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(host(options: options, selected: all));

    for (final option in options) {
      final node = tester.getSemantics(find.text(option.label));
      final data = node.getSemanticsData();
      expect(
        data.label,
        option.label,
        reason: '"${option.label}" is announced as "${data.label}"',
      );
      expect(
        data.flagsCollection.isButton,
        isTrue,
        reason: '"${option.label}" is not announced as a control',
      );
    }

    handle.dispose();
  });

  testWidgets('the selected option is announced as selected, and only it', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(host(options: options, selected: work));

    final selected = tester.getSemantics(find.text('Work')).getSemanticsData();
    expect(selected.flagsCollection.isSelected, Tristate.isTrue);

    for (final label in ['All notes', '#tea']) {
      final data = tester.getSemantics(find.text(label)).getSemanticsData();
      expect(
        data.flagsCollection.isSelected,
        Tristate.isFalse,
        reason: '"$label" claims to be the selected scope',
      );
    }

    handle.dispose();
  });

  testWidgets('one semantics node per option, matched once', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(host(options: options, selected: all));

    expect(find.bySemanticsLabel('Work'), findsOneWidget);
    expect(find.bySemanticsLabel('#tea'), findsOneWidget);

    handle.dispose();
  });

  testWidgets('choosing an unselected option reports it, and the selected one '
      'is inert', (tester) async {
    final handle = tester.ensureSemantics();
    ScopeOption<_Scope>? chosen;
    await tester.pumpWidget(
      host(
        options: options,
        selected: all,
        onSelected: (option) => chosen = option,
      ),
    );

    await tester.tap(find.text('#tea'));
    expect(chosen?.scope, 'tag:tea');

    chosen = null;
    await tester.tap(find.text('All notes'));
    expect(chosen, isNull);

    handle.dispose();
  });

  testWidgets('accessibility is reachable through the semantics tree', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(host(options: options, selected: tea));

    final node = tester.getSemantics(find.text('#tea'));
    expect(
      node.getSemanticsData().hasAction(SemanticsAction.tap),
      isFalse,
      reason: 'the already-chosen scope is still offering to change to itself',
    );
    expect(
      tester
          .getSemantics(find.text('Work'))
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isTrue,
    );

    handle.dispose();
  });
}
