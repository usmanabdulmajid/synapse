library;

export 'notebook_file_store_stub.dart'
    if (dart.library.js_interop) 'notebook_file_store_web.dart'
    if (dart.library.io) 'notebook_file_store_io.dart';
