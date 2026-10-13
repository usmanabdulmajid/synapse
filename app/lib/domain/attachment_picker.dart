library;

import 'dart:typed_data';

abstract interface class ImagePicker {
  Future<ImagePickResult> pickImageBytes();
}

sealed class ImagePickResult {
  const ImagePickResult();

  const factory ImagePickResult.picked(Uint8List bytes) = PickedImage;

  const factory ImagePickResult.cancelled() = CancelledPick;

  const factory ImagePickResult.failed(String detail) = FailedPick;

  const factory ImagePickResult.denied(String detail) = DeniedPick;
}

final class PickedImage extends ImagePickResult {
  const PickedImage(this.bytes);

  final Uint8List bytes;
}

final class CancelledPick extends ImagePickResult {
  const CancelledPick();
}

final class FailedPick extends ImagePickResult {
  const FailedPick(this.detail);

  final String detail;
}

final class DeniedPick extends ImagePickResult {
  const DeniedPick(this.detail);

  final String detail;
}
