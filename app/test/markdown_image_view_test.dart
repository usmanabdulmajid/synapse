library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_core/synapse_core.dart';

Widget hosted(Widget child) => MaterialApp(
  theme: SynapseTheme.light,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  group('MarkdownView, a positioned image', () {
    testWidgets('draws what the builder returns for the marker', (
      tester,
    ) async {
      MarkdownImage? asked;
      await tester.pumpWidget(
        hosted(
          MarkdownView(
            '![Route map](synapse-attachment:abc-1)',
            imageBuilder: (context, image) {
              asked = image;
              return const Text('the picture itself');
            },
          ),
        ),
      );

      expect(asked?.attachmentId, 'abc-1');
      expect(asked?.alt, 'Route map');
      expect(find.text('the picture itself'), findsOneWidget);
    });

    testWidgets('states the absence when the attachment is gone', (
      tester,
    ) async {
      await tester.pumpWidget(
        hosted(
          MarkdownView(
            '![Route map](synapse-attachment:gone)',
            imageBuilder: (context, image) => null,
          ),
        ),
      );

      expect(
        find.text('Image not available: Route map'),
        findsOneWidget,
        reason:
            'a marker whose attachment is gone must say so, and must name '
            'what is missing using the note\'s own words',
      );

      expect(find.textContaining('synapse-attachment'), findsNothing);
    });

    testWidgets('states the absence when there is no way to resolve one', (
      tester,
    ) async {
      await tester.pumpWidget(
        hosted(const MarkdownView('![](synapse-attachment:gone)')),
      );

      expect(find.text('Image not available'), findsOneWidget);
    });

    testWidgets('renders in place between the paragraphs around it', (
      tester,
    ) async {
      await tester.pumpWidget(
        hosted(
          MarkdownView(
            'Before the picture.\n\n'
            '![Route map](synapse-attachment:abc-1)\n\n'
            'After the picture.',
            imageBuilder: (context, image) => const Text('the picture itself'),
          ),
        ),
      );

      expect(find.text('Before the picture.'), findsOneWidget);
      expect(find.text('the picture itself'), findsOneWidget);
      expect(find.text('After the picture.'), findsOneWidget);
    });
  });
}
