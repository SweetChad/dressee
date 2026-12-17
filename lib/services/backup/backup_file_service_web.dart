// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:async';
import 'dart:html' as html;

import 'backup_file_api.dart';

BackupFileService createBackupFileService() => _WebBackupFileService();

class _WebBackupFileService implements BackupFileService {
  @override
  Future<bool> exportBackup(String contents) async {
    final blob = html.Blob(<Object>[
      contents,
    ], 'application/json;charset=utf-8');
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: url)
      ..download = 'dressee-backup.json'
      ..style.display = 'none';
    html.document.body?.append(anchor);
    anchor.click();
    anchor.remove();
    html.Url.revokeObjectUrl(url);
    return true;
  }

  @override
  Future<String?> importBackup() {
    final completer = Completer<String?>();
    final input = html.FileUploadInputElement()
      ..accept = '.json,application/json'
      ..style.display = 'none';
    html.document.body?.append(input);
    input.onChange.listen((_) async {
      final files = input.files;
      final file = files == null || files.isEmpty ? null : files.first;
      if (file == null) {
        if (!completer.isCompleted) {
          completer.complete(null);
        }
      } else {
        final reader = html.FileReader()..readAsText(file);
        await reader.onLoad.first;
        if (!completer.isCompleted) {
          completer.complete(reader.result as String?);
        }
      }
      input.remove();
    });
    input.click();
    return completer.future;
  }
}
