// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:async';
import 'dart:html' as html;
import 'dart:typed_data';

import 'backup_file_api.dart';

BackupFileService createBackupFileService() => _WebBackupFileService();

class _WebBackupFileService implements BackupFileService {
  @override
  Future<bool> exportBackup(Stream<List<int>> contents) async {
    final chunks = <Uint8List>[];
    await for (final chunk in contents) {
      chunks.add(chunk is Uint8List ? chunk : Uint8List.fromList(chunk));
    }
    final blob = html.Blob(chunks, 'application/zip');
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: url)
      ..download = 'dressee-backup.zip'
      ..style.display = 'none';
    html.document.body?.append(anchor);
    anchor.click();
    anchor.remove();
    html.Url.revokeObjectUrl(url);
    return true;
  }

  @override
  Future<List<int>?> importBackup() {
    final completer = Completer<List<int>?>();
    final input = html.FileUploadInputElement()
      ..accept = '.zip,.json,application/zip,application/json'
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
        final reader = html.FileReader()..readAsArrayBuffer(file);
        await reader.onLoad.first;
        if (!completer.isCompleted) {
          final result = reader.result;
          completer.complete(
            result is ByteBuffer ? Uint8List.view(result) : null,
          );
        }
      }
      input.remove();
    });
    input.click();
    return completer.future;
  }
}
