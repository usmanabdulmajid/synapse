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
      sources: const [
        AnswerSource(
          marker: 1,
          title: 'Move-in day',
          paper: 'pink',
          excerpt: _passage,
          metadata: 'Saved October 3',
          subtitle: 'Matched on keywords',
          onTap: _noop,
        ),
      ],
    ),
    const Size(400, 520),
  ),
  _State(
    'cited_with_other',
    AnswerPanel(
      text: 'The spare key is under the flowerpot [1].',
      verdict: AnswerVerdict.cited,
      sources: const [
        AnswerSource(
          marker: 1,
          title: 'Move-in day',
          paper: 'pink',
          excerpt: _passage,
          metadata: 'Saved October 3',
          subtitle: 'Matched on keywords',
          onTap: _noop,
        ),
      ],
      otherSourceCount: 1,
      onViewOtherSources: _noop,
    ),
    const Size(400, 720),
  ),
  _State(
    'uncited',
    const AnswerPanel(
      text: 'The key is somewhere in the house, I think.',
      verdict: AnswerVerdict.uncited,
    ),
    const Size(400, 260),
  ),
  _State(
    'ungrounded',
    const AnswerPanel(
      text: 'The key is in the shed [7].',
      verdict: AnswerVerdict.ungrounded,
      rejectedMarkers: [7],
    ),
    const Size(400, 300),
  ),
  _State(
    'not_in_notes',
    const AnswerPanel(text: notInNotesSentinel, verdict: AnswerVerdict.refusal),
    const Size(400, 220),
  ),
];

void _noop() {}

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
