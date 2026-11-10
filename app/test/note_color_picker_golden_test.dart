@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/presentation/editor/note_color_picker.dart';

import 'support/golden_support.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    ensureGoldenDirectory();
    await loadTestFonts();
  });

  for (final brightness in Brightness.values) {
    final mode = brightness.name;

    testWidgets('the paper picker golden — $mode', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 520));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: brightness == Brightness.light
              ? SynapseTheme.light
              : SynapseTheme.dark,
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () => showNoteColorPicker(
                    context,
                    selected: SynapsePaperTone.yellow,
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(Dialog),
        matchesGoldenFile('goldens/note_color_picker_$mode.png'),
      );
    });
  }
}
