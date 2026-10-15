@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_core/synapse_core.dart';

import 'support/golden_support.dart';

class _State {
  const _State(this.name, this.panel, this.size);

  final String name;

  final AnswerPanel panel;

  final Size size;
}

const String _passage =
    'Front door code is 4417. The spare key is under the third flowerpot on '
    'the left, behind the lavender.';

final List<_State> _states = [
  _State(
    'cited',
    AnswerPanel(
      text: 'The spare key is under the flowerpot [1].',
      verdict: AnswerVerdict.cited,
      citedMarkers: const [1],
      sources: const [
        AnswerSource(
          marker: 1,
          title: _passage,
          subtitle: 'matched on keywords',
        ),
      ],
    ),

    const Size(400, 440),
  ),
  _State(
    'uncited',
    const AnswerPanel(
      text: 'The key is somewhere in the house, I think.',
      verdict: AnswerVerdict.uncited,
    ),
    const Size(400, 200),
  ),
  _State(
    'ungrounded',
    const AnswerPanel(
      text: 'The key is in the shed [7].',
      verdict: AnswerVerdict.ungrounded,
      rejectedMarkers: [7],
    ),
    const Size(400, 240),
  ),
  _State(
    'not_in_notes',
    const AnswerPanel(text: notInNotesSentinel, verdict: AnswerVerdict.refusal),
    const Size(400, 160),
  ),
];

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    ensureGoldenDirectory();
    await loadTestFonts();
  });

  for (final state in _states) {
    for (final brightness in Brightness.values) {
      final mode = brightness.name;

      testWidgets('the answer panel ${state.name} — $mode', (tester) async {
        await tester.pumpWidget(
          goldenSurfaceFor(state.panel, brightness, size: state.size),
        );
        await tester.pumpAndSettle();

        await expectLater(
          find.byKey(goldenSurface),
          matchesGoldenFile('goldens/answer_panel_${state.name}_$mode.png'),
        );
      });
    }
  }
}
