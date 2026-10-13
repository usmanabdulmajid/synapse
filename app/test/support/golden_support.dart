library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

const Key goldenSurface = Key('golden-surface');

Widget goldenSurfaceFor(
  Widget child,
  Brightness brightness, {
  Size size = const Size(360, 120),
}) {
  final base = brightness == Brightness.light
      ? SynapseTheme.light
      : SynapseTheme.dark;

  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: base.copyWith(textTheme: base.textTheme.apply(fontFamily: 'Roboto')),
    home: Scaffold(
      body: Center(
        child: RepaintBoundary(
          key: goldenSurface,
          child: SizedBox.fromSize(
            size: size,
            child: ColoredBox(
              color: base.colorScheme.surface,
              child: Center(
                child: Padding(padding: const EdgeInsets.all(16), child: child),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> loadTestFonts() async {
  final text = FontLoader('Roboto')
    ..addFont(rootBundle.load('test/fonts/Roboto-Regular.ttf'))
    ..addFont(rootBundle.load('test/fonts/Roboto-Medium.ttf'));
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('test/fonts/MaterialIcons-Regular.otf'));
  await Future.wait([text.load(), icons.load()]);
}

void ensureGoldenDirectory() {
  final previous = goldenFileComparator;
  goldenFileComparator = _DirectoryCreatingComparator(previous);
}

class _DirectoryCreatingComparator implements GoldenFileComparator {
  _DirectoryCreatingComparator(this._inner);

  final GoldenFileComparator _inner;

  @override
  Future<bool> compare(Uint8List bytes, Uri golden) =>
      _inner.compare(bytes, golden);

  @override
  Future<void> update(Uri golden, Uint8List bytes) async {
    final file = _inner.getTestUri(golden, null);
    await Directory(file.resolve('.').toFilePath()).create(recursive: true);
    await _inner.update(golden, bytes);
  }

  @override
  Uri getTestUri(Uri key, int? version) => _inner.getTestUri(key, version);
}
