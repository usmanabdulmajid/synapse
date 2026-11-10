library;

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart' as picker;
import 'package:synapse_app/core/failure.dart';
import 'package:synapse_app/data/app_database.dart';
import 'package:synapse_app/data/image_picker.dart';
import 'package:synapse_app/data/note_repository_impl.dart';
import 'package:synapse_app/data/providers.dart';
import 'package:synapse_app/domain/attachment_picker.dart';
import 'package:synapse_app/domain/entities.dart';
import 'package:synapse_app/presentation/editor/note_inline_image.dart';

import 'note_editor_toolbar_test.dart' show focusAndRaiseKeyboard, toolbarKey;
import 'support/fake_image_picker.dart';
import 'support/note_body.dart';
import 'support/test_harness.dart';
import 'support/strings.dart';

class _DenyingPicker implements picker.ImagePicker {
  _DenyingPicker(this.code);

  final String code;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<picker.XFile?> pickImage({
    required picker.ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    picker.CameraDevice preferredCameraDevice = picker.CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    throw PlatformException(
      code: code,
      message: 'The user did not allow access.',
    );
  }
}

const String denial =
    'Synapse does not have permission to open your photos, so the image was '
    'never read. Allow photo access for Synapse in your device settings, then '
    'attach it again.';

void main() {
  group('the platform error code is read as a refusal, and only a refusal', () {
    test('a refused photo library becomes a denied pick, not a bad file', () async {
      final pickerUnderTest = PlatformImagePicker(
        delegate: _DenyingPicker('photo_access_denied'),
      );

      final result = await pickerUnderTest.pickImageBytes();

      expect(
        result,
        isA<DeniedPick>(),
        reason: 'the plugin said the *user* refused, which is its own outcome',
      );
      final detail = (result as DeniedPick).detail;
      expect(
        detail,
        contains('permission'),
        reason: 'the reader is told what actually happened',
      );
      expect(
        detail,
        contains('photos'),
        reason: 'and which permission, since allowing one is not allowing all',
      );
      expect(
        detail,
        isNot(contains('could not be read')),
        reason:
            'nothing was read because nothing was handed over; blaming the file '
            'would be a statement about the reader\'s photograph that is false',
      );
    });

    test('a refused camera becomes a denied pick naming the camera', () async {
      final result = await PlatformImagePicker(
        delegate: _DenyingPicker('camera_access_denied'),
      ).pickImageBytes();

      expect(result, isA<DeniedPick>());
      expect((result as DeniedPick).detail, contains('camera'));
      expect(result.detail, contains('permission'));
    });

    test('an error nobody classified stays a plain failure', () async {
      final result = await PlatformImagePicker(
        delegate: _DenyingPicker('multiple_request'),
      ).pickImageBytes();

      expect(result, isA<FailedPick>());
      expect(result, isNot(isA<DeniedPick>()));
      expect((result as FailedPick).detail, contains('could not be read'));
    });

    test('the classifier names the two codes the plugin documents', () {
      expect(deniedAccessMessage('photo_access_denied'), isNotNull);
      expect(deniedAccessMessage('camera_access_denied'), isNotNull);
      expect(deniedAccessMessage('photo_access_denied'), contains('photos'));
      expect(deniedAccessMessage('camera_access_denied'), contains('camera'));
      expect(deniedAccessMessage('invalid_source'), isNull);
      expect(deniedAccessMessage(''), isNull);

      expect(deniedAccessMessage('photo_access_denied'), denial);
    });
  });

  group('the repository reports a refusal as a permission failure', () {
    late AppDatabase database;
    late DriftNoteRepository repository;

    setUp(() {
      database = createTestDatabase();
      repository = DriftNoteRepository(
        database: database,
        embeddingProviderId: LocalHashEmbeddingProvider().providerId,
      );
    });

    tearDown(() => database.close());

    test('a denied pick is a distinct failure, and stores nothing', () async {
      await repository.saveNote(
        Note(
          id: 'n',
          title: 'A note',
          body: 'The body.',
          updatedAt: DateTime(2026, 10, 3),
          createdAt: DateTime(2026, 10, 3),
        ),
      );

      final result = await repository.attachImage(
        noteId: 'n',
        picked: const ImagePickResult.denied(denial),
      );

      final failure = result.failureOrNull;
      expect(
        failure,
        isA<PhotoPermissionFailure>(),
        reason: 'a refusal is its own kind of failure',
      );

      expect(failure, isNot(isA<UnreadableAttachmentFailure>()));
      expect(failure, isNot(isA<TextRecognitionFailure>()));
      expect(
        (failure! as PhotoPermissionFailure).detail,
        denial,
        reason:
            'the sentence composed where the code was read is the one shown',
      );
      expect(failure.isRetryable, isTrue);
      expect(
        await database.attachmentCount(),
        0,
        reason: 'a refusal stores no row at all',
      );
    });
  });

  group('the note states permission, and does not blame the photograph', () {
    testWidgets('the denial sentence is on the note and readable', (
      tester,
    ) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final container = createTestContainer(database);
      await repositoryOf(container).saveNote(
        Note(
          id: 'n',
          title: 'A note',
          body: 'The body is still here.',
          updatedAt: DateTime(2026, 10, 3),
          createdAt: DateTime(2026, 10, 3),
        ),
      );

      final handle = tester.ensureSemantics();
      await pumpApp(
        tester,
        database,
        initialLocation: '/notes/n',
        imagePicker: FakeImagePicker(const ImagePickResult.denied(denial)),
      );

      addTearDown(tester.view.reset);
      await focusAndRaiseKeyboard(tester);
      await tester.tap(toolbarKey('Image'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final notice = find.byKey(inlineImageFailureNotice);
      expect(
        notice,
        findsOneWidget,
        reason: 'the failure is stated on the note',
      );
      final sentence = find.descendant(
        of: notice,
        matching: find.text(englishStrings.errorPhotoPermission),
      );
      expect(sentence, findsOneWidget);

      expect(
        tester.getSemantics(sentence).getSemanticsData().label,
        englishStrings.errorPhotoPermission,
        reason: 'the notice is announced as the sentence it shows',
      );

      expect(
        find.textContaining('not an image this app can show'),
        findsNothing,
      );
      expect(find.textContaining('could not be read'), findsNothing);
      expect(bodyText(tester), 'The body is still here.');
      handle.dispose();
    });
  });
}
