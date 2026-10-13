library;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart' as picker;

import '../domain/attachment_picker.dart';

String? deniedAccessMessage(String code) => switch (code) {
  'photo_access_denied' =>
    'Synapse does not have permission to open your photos, so the image was '
        'never read. Allow photo access for Synapse in your device settings, '
        'then attach it again.',
  'camera_access_denied' =>
    'Synapse does not have permission to use the camera, so no photograph was '
        'taken. Allow camera access for Synapse in your device settings, then '
        'try again.',
  _ => null,
};

class PlatformImagePicker implements ImagePicker {
  PlatformImagePicker({picker.ImagePicker? delegate})
    : _picker = delegate ?? picker.ImagePicker();

  final picker.ImagePicker _picker;

  @override
  Future<ImagePickResult> pickImageBytes() async {
    try {
      final chosen = await _picker.pickImage(
        source: picker.ImageSource.gallery,
      );

      if (chosen == null) return const ImagePickResult.cancelled();
      final bytes = await chosen.readAsBytes();
      return ImagePickResult.picked(bytes);
    } on PlatformException catch (error) {
      debugPrint('synapse: image pick failed: ${error.code}: ${error.message}');
      final denied = deniedAccessMessage(error.code);
      if (denied != null) return ImagePickResult.denied(denied);
      return const ImagePickResult.failed(
        'That image could not be read from your device.',
      );
    } on Object catch (error) {
      debugPrint('synapse: image pick failed: $error');
      return const ImagePickResult.failed(
        'That image could not be read from your device.',
      );
    }
  }
}
