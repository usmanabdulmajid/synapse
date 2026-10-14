library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart' show ShareResultStatus;
import 'package:synapse_app/data/notebook_export_handoff.dart';
import 'package:synapse_app/domain/notebook_file_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const name = 'synapse-notebook-2026-02-01.synapse.md';

  test('a chosen target means the file left the app, under its own name', () {
    final outcome = outcomeForShare(
      status: ShareResultStatus.success,
      name: name,
    );

    expect(outcome, isA<FileWritten>());
    expect((outcome as FileWritten).name, name);
  });

  test('a dismissed sheet is cancelled — not a failure, and not a write', () {
    final outcome = outcomeForShare(
      status: ShareResultStatus.dismissed,
      name: name,
    );

    expect(outcome, isA<FileWriteCancelled>());
    expect(
      outcome,
      isNot(isA<FileWriteFailed>()),
      reason: 'changing your mind is not an error to show',
    );
    expect(
      outcome,
      isNot(isA<FileWritten>()),
      reason: 'nothing was handed over, so nothing may be reported as saved',
    );
  });

  test('a result the platform could not report is not a failure', () {
    final outcome = outcomeForShare(
      status: ShareResultStatus.unavailable,
      name: name,
    );

    expect(outcome, isA<FileWritten>());
    expect((outcome as FileWritten).name, name);
  });

  test(
    'a machine with no share sheet is told so, not left believing',
    () async {
      final outcome = await shareWithSystemSheet(
        path: '${Directory.systemTemp.path}/does-not-need-to-exist.synapse.md',
        name: 'synapse-notebook-2026-02-01.synapse.md',
      );

      expect(outcome, isA<FileWriteFailed>());
      expect(
        (outcome as FileWriteFailed).detail,
        contains('has not left Synapse'),
        reason:
            'the sentence says the file stayed in the app, which is the fact',
      );
    },
  );
}
