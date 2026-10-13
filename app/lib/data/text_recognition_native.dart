library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:synapse_core/synapse_core.dart';

import '../core/failure.dart';
import '../core/result.dart';
import '../domain/text_extraction.dart';
import 'text_recognition.dart';
import 'text_recognition_mapping.dart';

class OnDeviceTextExtractor implements TextExtractor {
  const OnDeviceTextExtractor({this.script = TextRecognitionScript.latin});

  final TextRecognitionScript script;

  @override
  String get recogniserId => 'mlkit-on-device-${script.name}';

  @override
  bool get isAvailable => true;

  @override
  Future<Result<ImageText>> extract(Uint8List bytes) async {
    final recognizer = TextRecognizer(script: script);
    Directory? workspace;
    try {
      workspace = await Directory.systemTemp.createTemp('synapse-image-text');
      final copy = File('${workspace.path}/page.${_extensionFor(bytes)}');
      await copy.writeAsBytes(bytes, flush: true);

      final recognised = await recognizer.processImage(
        InputImage.fromFilePath(copy.path),
      );
      return Ok(
        imageTextFromRecognised(
          text: recognised.text,
          blocks: recognised.blocks,
        ),
      );
    } on Object catch (error) {
      debugPrint('synapse: on-device recognition failed: $error');
      return Err(
        TextRecognitionFailure(
          'The text in that image could not be read on this device.',
          recogniserId: recogniserId,
        ),
      );
    } finally {
      try {
        await recognizer.close();
      } on Object catch (error) {
        debugPrint('synapse: could not close the recogniser: $error');
      }
      if (workspace != null) {
        try {
          await workspace.delete(recursive: true);
        } on Object catch (error) {
          debugPrint('synapse: could not remove the temporary image: $error');
        }
      }
    }
  }
}

String _extensionFor(Uint8List bytes) => switch (ImageFormat.detect(bytes)) {
  ImageFormat.png => 'png',
  ImageFormat.jpeg => 'jpg',
  ImageFormat.gif => 'gif',
  ImageFormat.webp => 'webp',
  null => 'img',
};

TextExtractor platformTextExtractor() => Platform.isAndroid || Platform.isIOS
    ? const OnDeviceTextExtractor()
    : const SubstituteTextExtractor();
