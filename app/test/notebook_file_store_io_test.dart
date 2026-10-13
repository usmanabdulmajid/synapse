library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/notebook_file_store_io.dart';
import 'package:synapse_app/domain/notebook_file_store.dart';

void main() {
  late Directory folder;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('synapse-export-test');
    addTearDown(() {
      if (folder.existsSync()) folder.deleteSync(recursive: true);
    });
  });

  PlatformNotebookFileStore store() =>
      PlatformNotebookFileStore(directory: () async => folder);

  test(
    'a written export is a file in the folder, and reads back unchanged',
    () async {
      const contents = '# A notebook\n\nWith a note in it.\n';

      final written = await store().writeText(
        suggestedName: 'synapse-notebook-2026-02-01.synapse.md',
        contents: contents,
      );

      expect(written, isA<FileWritten>());
      expect(
        (written as FileWritten).name,
        'synapse-notebook-2026-02-01.synapse.md',
      );
      expect(
        File('${folder.path}/synapse-notebook-2026-02-01.synapse.md')
            .existsSync(),
        isTrue,
        reason: 'an export is a real file a person can find',
      );

      final read = await store().readText();
      expect(read, isA<FileChosen>());
      final chosen = read as FileChosen;
      expect(chosen.name, 'synapse-notebook-2026-02-01.synapse.md');
      expect(chosen.contents, contents);
    },
  );

  test('an empty folder says so instead of failing obscurely', () async {
    final read = await store().readText();

    expect(read, isA<FileReadFailed>());
    expect((read as FileReadFailed).detail, contains(folder.path));
    expect(read.detail, contains('nothing to import'));
  });

  test('the newest export is the one that is read', () async {
    final older = File('${folder.path}/older.synapse.md')
      ..writeAsStringSync('the older export');

    older.setLastModifiedSync(DateTime(2026, 1, 1));
    final newer = File('${folder.path}/newer.synapse.md')
      ..writeAsStringSync('the newer export');
    newer.setLastModifiedSync(DateTime(2026, 2, 1));

    final read = await store().readText();

    expect(read, isA<FileChosen>());
    expect((read as FileChosen).name, 'newer.synapse.md');
    expect(read.contents, 'the newer export');
  });

  test('a file that is not an export is ignored when choosing', () async {
    File('${folder.path}/not-an-export.md').writeAsStringSync('just a note');

    final read = await store().readText();

    expect(
      read,
      isA<FileReadFailed>(),
      reason: 'the suffix is what says a file is an export this app can read',
    );
  });
}
