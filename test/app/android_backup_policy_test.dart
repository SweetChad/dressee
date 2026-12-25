import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _manifest = 'android/app/src/main/AndroidManifest.xml';
const _rules = 'android/app/src/main/res/xml/backup_rules.xml';
const _extraction = 'android/app/src/main/res/xml/data_extraction_rules.xml';

void main() {
  test('the manifest states an explicit Auto Backup policy', () {
    final source = File(_manifest).readAsStringSync();

    expect(
      source,
      contains('android:allowBackup="false"'),
      reason: 'Dressee keeps photos and wardrobe data on device only, so '
          'cloud backup of its private files must be switched off explicitly.',
    );
    expect(source, contains('android:dataExtractionRules="@xml/data_extraction_rules"'));
    expect(source, contains('android:fullBackupContent="@xml/backup_rules"'));
  });

  test('backup rules exclude the private app data', () {
    final rules = File(_rules).readAsStringSync();
    expect(rules, contains('<full-backup-content>'));
    expect(rules, contains('path="."'));
    expect(rules, contains('domain="file"'));
  });

  test('data extraction rules cover both device transfer and cloud backup', () {
    final rules = File(_extraction).readAsStringSync();
    expect(rules, contains('<data-extraction-rules>'));
    expect(rules, contains('<cloud-backup'));
    expect(rules, contains('<device-transfer>'));
    expect(rules, contains('disableIfNoEncryptionCapabilities="true"'));
  });
}
