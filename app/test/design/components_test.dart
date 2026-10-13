library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

import '../support/focus_stops.dart';

Widget hosted(Widget child, {Brightness brightness = Brightness.light}) {
  return MaterialApp(
    theme: brightness == Brightness.light
        ? SynapseTheme.light
        : SynapseTheme.dark,
    home: Scaffold(
      body: Center(child: SizedBox(width: 360, child: child)),
    ),
  );
}

Color? chipFill(WidgetTester tester) {
  final container = tester.widget<AnimatedContainer>(
    find.descendant(
      of: find.byType(CitationChip),
      matching: find.byType(AnimatedContainer),
    ),
  );
  return (container.decoration as BoxDecoration?)?.color;
}

NoteCard sourceCard({VoidCallback? onTap}) => NoteCard(
  title: 'Front door code is 4417.',
  subtitle: 'matched on keywords',
  citation: const CitationChip(marker: 1),
  onTap: onTap,
);

void main() {
  group('CitationChip', () {
    testWidgets(
      'carries its marker as text, so colour is not the only signal',
      (tester) async {
        await tester.pumpWidget(hosted(const CitationChip(marker: 3)));

        expect(find.text('3'), findsOneWidget);
      },
    );

    testWidgets(
      'marks a retrieved-but-uncited passage, rather than blanking it',
      (tester) async {
        await tester.pumpWidget(hosted(const CitationChip(marker: null)));

        expect(find.text('–'), findsOneWidget);
      },
    );

    testWidgets('takes its fill from the token tier, in both modes', (
      tester,
    ) async {
      await tester.pumpWidget(hosted(const CitationChip(marker: 1)));
      final light = chipFill(tester);
      expect(
        light,
        SynapseColors.of(SynapseTheme.light.colorScheme).primaryContainer,
      );

      await tester.pumpWidget(
        hosted(const CitationChip(marker: 1), brightness: Brightness.dark),
      );
      await tester.pumpAndSettle();
      final dark = chipFill(tester);
      expect(
        dark,
        SynapseColors.of(SynapseTheme.dark.colorScheme).primaryContainer,
      );

      expect(light, isNot(dark));
    });

    testWidgets('names itself, so a marker is not read as a bare number', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      await tester.pumpWidget(hosted(const CitationChip(marker: 2)));

      expect(
        tester.getSemantics(find.byType(CitationChip)),
        isSemantics(label: 'Citation 2'),
      );
      handle.dispose();
    });
  });

  group('InlineNotice', () {
    testWidgets('says its message once, with the glyph as decoration', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      await tester.pumpWidget(hosted(const InlineNotice(message: 'Checking…')));

      expect(find.text('Checking…'), findsOneWidget);

      expect(find.bySemanticsLabel('Checking…'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('takes its colour from the tone, in both modes', (
      tester,
    ) async {
      for (final brightness in [Brightness.light, Brightness.dark]) {
        final expected = brightness == Brightness.light
            ? SynapseColors.light().error
            : SynapseColors.dark().error;

        await tester.pumpWidget(
          hosted(
            const InlineNotice(
              message: 'Notes will be lost.',
              tone: NoticeTone.error,
            ),
            brightness: brightness,
          ),
        );
        await tester.pumpAndSettle();

        final icon = tester.widget<Icon>(
          find.descendant(
            of: find.byType(InlineNotice),
            matching: find.byType(Icon),
          ),
        );
        expect(icon.color, expected);
      }
    });
  });

  group('NoteCard', () {
    testWidgets('shows the note text and why it was retrieved', (tester) async {
      await tester.pumpWidget(hosted(sourceCard()));

      expect(find.text('Front door code is 4417.'), findsOneWidget);
      expect(find.text('matched on keywords'), findsOneWidget);
    });

    testWidgets('is exactly one focus stop', (tester) async {
      final handle = tester.ensureSemantics();

      await tester.pumpWidget(hosted(sourceCard(onTap: () {})));
      final node = tester.getSemantics(find.byType(NoteCard));

      expect(node, isSemantics(hasTapAction: true));
      final label = node.getSemanticsData().label;
      expect(label, contains('Front door code is 4417.'));
      expect(label, contains('matched on keywords'));
      expect(label, contains('Citation 1'));

      expect(
        find.bySemanticsLabel(RegExp('Front door code is 4417.')),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('raises onTap, and is inert without one', (tester) async {
      final handle = tester.ensureSemantics();

      var taps = 0;
      await tester.pumpWidget(hosted(sourceCard(onTap: () => taps++)));
      await tester.tap(find.byType(NoteCard));
      expect(taps, 1);

      await tester.pumpWidget(hosted(const NoteCard(title: 'House')));
      expect(
        tester.getSemantics(find.byType(NoteCard)),
        isSemantics(hasTapAction: false),
      );
      handle.dispose();
    });

    testWidgets('a long press is a gesture on the same one stop', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      var longPresses = 0;
      await tester.pumpWidget(
        hosted(
          NoteCard(
            title: 'House',
            subtitle: 'The key code is 4417.',
            onTap: () {},
            onLongPress: () => longPresses++,
          ),
        ),
      );
      await tester.longPress(find.byType(NoteCard));
      expect(longPresses, 1);

      final node = tester.getSemantics(find.byType(NoteCard));
      expect(node, isSemantics(hasTapAction: true, hasLongPressAction: true));
      final label = node.getSemanticsData().label;
      expect(label, contains('House'));
      expect(label, contains('The key code is 4417.'));
      expect(find.bySemanticsLabel(RegExp('House')), findsOneWidget);

      expect(
        tapTargetsInside(find.byType(NoteCard)),
        1,
        reason: 'the card is one focus stop, not one per gesture and control',
      );
      handle.dispose();
    });
  });

  group('MarkedText', () {
    List<String> marked(List<InlineSpan> spans) {
      final runs = <String>[];
      void walk(InlineSpan span) {
        if (span is! TextSpan) return;
        if (span.style?.backgroundColor != null &&
            (span.text ?? '').isNotEmpty) {
          runs.add(span.text!);
        }
        for (final child in span.children ?? const <InlineSpan>[]) {
          walk(child);
        }
      }

      for (final span in spans) {
        walk(span);
      }
      return runs;
    }

    TextStyle? firstMarkStyle(WidgetTester tester) {
      TextStyle? found;
      final rich = tester.widget<RichText>(
        find.descendant(
          of: find.byType(MarkedText),
          matching: find.byType(RichText),
        ),
      );
      void walk(InlineSpan span) {
        if (span is! TextSpan || found != null) return;
        if (span.style?.backgroundColor != null) {
          found = span.style;
          return;
        }
        for (final child in span.children ?? const <InlineSpan>[]) {
          walk(child);
        }
      }

      walk(rich.text);
      return found;
    }

    testWidgets('marks the named range and leaves the rest alone', (
      tester,
    ) async {
      await tester.pumpWidget(
        hosted(
          const MarkedText(
            'the flowerpot by the door',
            marks: [TextRange(start: 4, end: 13)],
          ),
        ),
      );

      final rich = tester.widget<RichText>(
        find.descendant(
          of: find.byType(MarkedText),
          matching: find.byType(RichText),
        ),
      );
      expect(rich.text.toPlainText(), 'the flowerpot by the door');
      expect(marked([rich.text]), ['flowerpot']);
    });

    testWidgets('a range past the end is clamped rather than thrown', (
      tester,
    ) async {
      await tester.pumpWidget(
        hosted(
          const MarkedText('short', marks: [TextRange(start: 3, end: 99)]),
        ),
      );

      final rich = tester.widget<RichText>(
        find.descendant(
          of: find.byType(MarkedText),
          matching: find.byType(RichText),
        ),
      );

      expect(marked([rich.text]), ['rt']);
    });

    for (final brightness in Brightness.values) {
      testWidgets('the mark is a declared role pair in ${brightness.name}', (
        tester,
      ) async {
        await tester.pumpWidget(
          hosted(
            const MarkedText(
              'the flowerpot',
              marks: [TextRange(start: 4, end: 13)],
            ),
            brightness: brightness,
          ),
        );

        final scheme = brightness == Brightness.light
            ? SynapseTheme.lightScheme
            : SynapseTheme.darkScheme;
        final mark = firstMarkStyle(tester);

        expect(
          mark?.backgroundColor,
          ColorRole.primaryContainer.resolve(scheme),
        );
        expect(mark?.color, ColorRole.onPrimaryContainer.resolve(scheme));

        expect(mark?.fontWeight, FontWeight.w600);
      });
    }
  });
}
