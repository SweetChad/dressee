import 'dart:convert';
import 'dart:io';

import 'package:dressee/l10n/l10n.dart';
import 'package:path_provider/path_provider.dart';

import 'backup_service.dart';
import 'file_photo_storage.dart';

PhotoBackupCodec createPlatformBackupPhotoCodec() => _IoPhotoBackupCodec();

class _IoPhotoBackupCodec implements PhotoBackupCodec {
  @override
  Future<String?> encode(String path) async {
    if (path.startsWith('data:')) return path;
    final file = File(path);
    if (!await file.exists()) return null;
    final extension = path.split('.').last.toLowerCase();
    final mime = switch (extension) {
      'png' => 'image/png',
      'gif' => 'image/gif',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
    return 'data:$mime;base64,${base64Encode(await file.readAsBytes())}';
  }

  @override
  Future<String> restore(String embedded, String oldPath) async {
    final match = RegExp(
      r'^data:([^;,]+);base64,(.*)$',
      dotAll: true,
    ).firstMatch(embedded);
    if (match == null) throw FormatException(appStrings.photoFormatInvalid);
    final extension = switch (match.group(1)) {
      'image/png' => '.png',
      'image/gif' => '.gif',
      'image/webp' => '.webp',
      _ => '.jpg',
    };
    final temp = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'dressee-import-${DateTime.now().microsecondsSinceEpoch}$extension',
    );
    await temp.writeAsBytes(base64Decode(match.group(2)!));
    try {
      final docs = await getApplicationDocumentsDirectory();
      final destination = Directory(
        '${docs.path}${Platform.pathSeparator}dressee'
        '${Platform.pathSeparator}photos',
      );
      return await FilePhotoStorage(destination).persist(temp.path);
    } finally {
      if (await temp.exists()) await temp.delete();
    }
  }
}
