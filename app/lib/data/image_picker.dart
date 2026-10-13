library;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:image_picker/image_picker.dart' as picker;

import '../domain/attachment_picker.dart';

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
    } on Object catch (error) {
      debugPrint('synapse: image pick failed: $error');
      return const ImagePickResult.failed(
        'That image could not be read from your device.',
      );
    }
  }
}
