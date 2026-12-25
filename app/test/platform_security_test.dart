import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _manifestPath = 'android/app/src/main/AndroidManifest.xml';

void main() {
  test('Android declares network access and disables app data backup', () {
    final manifest = File(_manifestPath).readAsStringSync();

    expect(
      manifest,
      contains('android.permission.INTERNET'),
      reason: 'hosted answers need network access in release builds',
    );
    expect(
      manifest,
      contains('android:allowBackup="false"'),
      reason: 'notes and credentials must not be copied by Android backup',
    );
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
      reason: 'Android 12 device transfer must not bypass the backup rule',
    );
    final rules = File('android/app/src/main/res/xml/data_extraction_rules.xml')
        .readAsStringSync();
    for (final section in ['cloud-backup', 'device-transfer']) {
      expect(
        rules,
        contains('<$section>'),
        reason: 'the $section exclusion is missing',
      );
    }
    for (final domain in [
      'root',
      'file',
      'database',
      'sharedpref',
      'external',
    ]) {
      expect(
        RegExp('domain="$domain"').allMatches(rules).length,
        2,
        reason: 'the $domain domain must be excluded from both transfers',
      );
    }
  });
}
