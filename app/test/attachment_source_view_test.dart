import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/domain/attachment_picker.dart';
import 'package:synapse_app/domain/entities.dart';

import 'support/image_bytes.dart';
import 'support/test_harness.dart';

const String _recognised =
    'The pressure was set to 1.2 bar at the last annual service.';

void main() {
  testWidgets('opening an image citation shows the image and its text', (
    tester,
  ) async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final repository = DriftNoteRepository(
      database: database,
      embeddingProviderId: LocalHashEmbeddingProvider().providerId,
    );
    await repository.saveNote(
      Note(
        id: 'boiler',
        title: 'Boiler',
        body: 'Keys are on the hook by the door.',
        updatedAt: DateTime(2026, 10, 3),
        createdAt: DateTime(2026, 10, 3),
      ),
    );
    final attached = await repository.attachImage(
      noteId: 'boiler',
      picked: PickedImage(pngWithText(_recognised)),
    );
    final attachmentId = attached.valueOrNull!.id;
    final passages = (await repository.recognisedTextOn(
      'boiler',
      attachmentId,
    )).valueOrNull!;
    final first = passages.first;

    await pumpApp(
      tester,
      database,
      initialLocation:
          '/notes/boiler?start=${first.start}&end=${first.end}'
          '&attachment=$attachmentId',
    );
    await tester.pumpAndSettle();

    expect(find.text('Attached image'), findsWidgets);
    expect(find.byType(Image), findsWidgets);
    final text = tester.widget<Text>(
      find.byKey(Key('attachment-source-${first.start}')),
    );
    expect(text.textSpan?.toPlainText(), first.text);
    final spans = (text.textSpan! as TextSpan).children!.whereType<TextSpan>();
    expect(
      spans.where((span) => span.style?.backgroundColor != null),
      isNotEmpty,
      reason: 'the cited span must be marked inside the recognised text',
    );
  });
}
