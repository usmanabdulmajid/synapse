library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/sample_notes.dart';
import 'package:synapse_app/design/design.dart';

void main() {
  group('the sample notebook', () {
    test('every paper it names is a declared tone', () {
      for (final note in sampleNotes) {
        final paper = note.paper;
        if (paper == null) continue;
        expect(
          SynapsePaperTone.byId(paper).id,
          paper,
          reason: '${note.id} names "$paper", which the palette does not know',
        );
      }
    });

    test('it shows several tones, and keeps the default among them', () {
      final named = sampleNotes
          .map((note) => SynapsePaperTone.byId(note.paper))
          .toSet();
      expect(named.length, greaterThanOrEqualTo(4));
      expect(
        sampleNotes.any((note) => note.paper == null),
        isTrue,
        reason:
            'a notebook where every card is coloured never shows the default',
      );
    });

    test('no two samples share an id, so seeding stays idempotent', () {
      expect(
        sampleNotes.map((note) => note.id).toSet(),
        hasLength(sampleNotes.length),
      );
    });
  });
}
