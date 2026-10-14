library;

import 'dart:io';
import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/data/notebook_file_store_io.dart';
import 'package:synapse_app/data/notebook_import_choice.dart';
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
    FilePicker? picker,
    void Function(String path, String name)? handed,
    Future<Directory> Function()? directory,
  }) => PlatformNotebookFileStore(
    directory: directory ?? () async => folder,
    picker: picker ?? () async => const FileReadCancelled(),
    handOff: ({required String path, required String name}) async {
      handed?.call(path, name);
      return sheet?.call() ?? FileWritten(name);
    },
  );

  File seedExport(String name, String contents) =>
      File('${folder.path}/$name')..writeAsStringSync(contents);

  test(
    'a written export is a file on disk, and is read back by its own name',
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

      final read = await store().readLastExport();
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

  test('choosing asks the platform, and reads what it answered', () async {
    var asked = 0;
    Future<FileReadOutcome> picker() async {
      asked++;

      return readChosenFile(
        XFile.fromData(
          Uint8List.fromList([35, 32, 110, 111, 116, 101, 115, 10]),
          path: 'from-downloads.synapse.md',
        ),
      );
    }

    final read = await store(picker: picker).readChosen();

    expect(asked, 1, reason: 'the platform is asked, not consulted');
    expect(read, isA<FileChosen>());
    final chosen = read as FileChosen;
    expect(
      chosen.name,
      'from-downloads.synapse.md',
      reason: 'the import names the file it read, not the one this app wrote',
    );
    expect(chosen.contents, '# notes\n');
  });

  test(
    'cancelling the chooser never falls back to the app\'s own export',
    () async {
      seedExport('an-old-export.synapse.md', 'what this app wrote last time');

      final read = await store(picker: () async => const FileReadCancelled())
          .readChosen();

      expect(
        read,
        isA<FileReadCancelled>(),
        reason:
            'nothing was chosen, so there is nothing to read; the defect was '
            'that an export sitting in the app\'s folder answered instead',
      );
      expect(read, isNot(isA<FileChosen>()));
      expect(read, isNot(isA<FileReadFailed>()));
    },
  );

  test(
    'a chooser that broke fails, and does not read the app\'s own folder',
    () async {
      seedExport('an-old-export.synapse.md', 'what this app wrote last time');

      final read = await store(
        picker: () async => const FileReadFailed(
          'A file could not be chosen. No documents app.',
        ),
      ).readChosen();

      expect(read, isA<FileReadFailed>());
      expect(
        (read as FileReadFailed).detail,
        'A file could not be chosen. No documents app.',
        reason:
            'the platform\'s own reason reaches the screen unchanged, and a '
            'broken chooser is never answered by a file the app already had',
      );
    },
  );

  test('a file the chooser cannot name is still named in the report', () async {
    final read = await store(
      picker: () async => readChosenFile(
        XFile.fromData(Uint8List.fromList([110, 111, 116, 101])),
      ),
    ).readChosen();

    expect(read, isA<FileChosen>());
    expect(
      (read as FileChosen).name,
      'the chosen file',
      reason:
          'the sentence the reader gets names the file, so an empty name would '
          'render as ": 1 note would be added."',
    );
  });

  test(
    'asking a host for a file fails, and does not read the app\'s folder',
    () async {
      seedExport('an-old-export.synapse.md', 'what this app wrote last time');

      final read = await pickWithSystemChooser();

      expect(
        read,
        isA<FileReadFailed>(),
        reason:
            'a host has no file chooser, and that must be a sentence rather than a '
            'silent read of the app\'s own export folder',
      );
      expect(read, isNot(isA<FileChosen>()));
      expect(read, isNot(isA<FileReadCancelled>()));
    },
  );

  group('reading the last export, the explicit shortcut', () {
    test('an empty folder says so instead of failing obscurely', () async {
      final read = await store().readLastExport();

      expect(read, isA<FileReadFailed>());
      expect((read as FileReadFailed).detail, contains(folder.path));
      expect(read.detail, contains('nothing to import'));
    });

    test('the newest export is the one that is read', () async {
      final older = seedExport('older.synapse.md', 'the older export');

      older.setLastModifiedSync(DateTime(2026, 1, 1));
      final newer = seedExport('newer.synapse.md', 'the newer export');
      newer.setLastModifiedSync(DateTime(2026, 2, 1));

      final read = await store().readLastExport();

      expect(read, isA<FileChosen>());
      expect((read as FileChosen).name, 'newer.synapse.md');
      expect(read.contents, 'the newer export');
    });

    test('a file that is not an export is ignored when choosing', () async {
      seedExport('not-an-export.md', 'just a note');

      final read = await store().readLastExport();

      expect(
        read,
        isA<FileReadFailed>(),
        reason: 'the suffix is what says a file is an export this app wrote',
      );
    });
  });
}
