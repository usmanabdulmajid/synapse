library;

import 'package:synapse_app/domain/attachment_picker.dart';

class FakeImagePicker implements ImagePicker {
  FakeImagePicker(this.result);

  ImagePickResult result;

  int calls = 0;

  @override
  Future<ImagePickResult> pickImageBytes() async {
    calls++;
    return result;
  }
}
