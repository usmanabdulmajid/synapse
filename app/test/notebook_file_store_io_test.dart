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

  PlatformNotebookFileStore store({
    FileWriteOutcome Function()? sheet,
    void Function(String path, String name)? handed,
    Future<Directory> Function()? directory,
  }) => PlatformNotebookFileStore(
    directory: directory ?? () async => folder,
    handOff: ({required String path, required String name}) async {
      handed?.call(path, name);
      return sheet?.call() ?? FileWritten(name);
    },
  );

  test(
    'a written export is a file on disk, and reads back unchanged',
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
        reason: 'the sheet can only hand over a file that exists',
      );

      final read = await store().readText();
      expect(read, isA<FileChosen>());
      final chosen = read as FileChosen;
      expect(chosen.name, 'synapse-notebook-2026-02-01.synapse.md');
      expect(chosen.contents, contents);
    },
  );

  test('the system is handed the export, by path and by name', () async {
    const contents = '# A notebook\n\nWith a note in it.\n';
    String? handedPath;
    String? handedName;

    final written =
        await store(
          handed: (path, name) {
            handedPath = path;
            handedName = name;
          },
        ).writeText(
          suggestedName: 'synapse-notebook-2026-02-01.synapse.md',
          contents: contents,
        );

    expect(written, isA<FileWritten>());
    expect(handedName, 'synapse-notebook-2026-02-01.synapse.md');
    expect(handedPath, isNotNull);
    expect(
      File(handedPath!).readAsStringSync(),
      contents,
      reason: 'the file the sheet is given holds what was exported',
    );
  });

  test(
    'a dismissed sheet is cancelled, not a failure and not a write',
    () async {
      final written = await store(sheet: () => const FileWriteCancelled())
          .writeText(suggestedName: 'x.synapse.md', contents: 'kept');

      expect(written, isA<FileWriteCancelled>());
      expect(written, isNot(isA<FileWriteFailed>()));
      expect(written, isNot(isA<FileWritten>()));
    },
  );

  test(
    'a sheet that could not be shown fails rather than reporting success',
    () async {
      final written = await store(
        sheet: () => const FileWriteFailed('This device has no share sheet.'),
      ).writeText(suggestedName: 'x.synapse.md', contents: 'kept');

      expect(written, isA<FileWriteFailed>());
      expect(
        (written as FileWriteFailed).detail,
        'This device has no share sheet.',
        reason: 'the platform\'s own reason reaches the screen unchanged',
      );
    },
  );

  test('a file that could not be written never opens a sheet', () async {
    var asked = 0;

    final written = await store(
      directory: () async => throw const FileSystemException('read-only'),
      handed: (_, _) => asked++,
    ).writeText(suggestedName: 'x.synapse.md', contents: 'kept');

    expect(written, isA<FileWriteFailed>());
    expect((written as FileWriteFailed).detail, contains('could not be saved'));
    expect(
      asked,
      0,
      reason: 'there is nothing to hand over, so no sheet may be opened',
    );
  });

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
