library;

import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart' show ShareResultStatus;
import 'package:synapse_app/data/note_share.dart';
import 'package:synapse_app/domain/note_sharing.dart';

void main() {
  group('the message a note is shared as', () {
    test('is the title, a blank line, and the body', () {
      expect(
        noteShareText(title: 'Front door', body: 'The code is 4417.'),
        'Front door\n\nThe code is 4417.',
      );
    });

    test('drops an empty half rather than starting with a gap', () {
      expect(
        noteShareText(title: '', body: 'The code is 4417.'),
        'The code is 4417.',
      );
      expect(noteShareText(title: 'Front door', body: '   '), 'Front door');
      expect(noteShareText(title: '  ', body: ''), '');
    });

    test(
      'is trimmed, so a note that starts with a newline does not either',
      () {
        expect(
          noteShareText(
            title: '  Front door  ',
            body: '\n\nThe code is 4417.\n',
          ),
          'Front door\n\nThe code is 4417.',
        );
      },
    );

    test('is text, not a link and not a file', () {
      final text = noteShareText(
        title: 'Front door',
        body: 'The code is 4417.',
      );
      expect(text, isNot(contains('://')));
      expect(text, isNot(contains('file:')));
      expect(text, isNot(contains('/Users/')));
    });
  });

  group('what the sheet reported', () {
    test('a chosen target, a dismissal, and an unknowable answer', () {
      expect(outcomeForNoteShare(ShareResultStatus.success), isA<NoteShared>());
      expect(
        outcomeForNoteShare(ShareResultStatus.dismissed),
        isA<NoteShareDismissed>(),
      );
      expect(
        outcomeForNoteShare(ShareResultStatus.unavailable),
        isA<NoteShared>(),
      );
    });

    test('only a failure carries a sentence for the reader', () {
      expect(
        const NoteShareFailed('it did not leave').message,
        'it did not leave',
      );
    });
  });
}
