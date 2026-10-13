library;

export 'text_recognition_stub.dart'
    if (dart.library.js_interop) 'text_recognition_web.dart'
    if (dart.library.io) 'text_recognition_native.dart';
