// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:convert';
import 'dart:html' as html;
import 'dart:typed_data';

import 'backup_service.dart';

PhotoBackupCodec createPlatformBackupPhotoCodec() => _WebPhotoBackupCodec();

class _WebPhotoBackupCodec implements PhotoBackupCodec {
  @override
  Future<String?> encode(String path) async {
    if (path.startsWith('data:')) return path;
    try {
      final request = await html.HttpRequest.request(
        path,
        responseType: 'arraybuffer',
      );
      final response = request.response;
      final bytes = response is ByteBuffer
          ? Uint8List.view(response)
          : response is Uint8List
          ? response
          : response is List<int>
          ? Uint8List.fromList(response)
          : null;
      if (bytes == null) return null;
      return 'data:${_mime(bytes)};base64,${base64Encode(bytes)}';
    } on Object catch (_) {
      return null;
    }
  }

  @override
  Future<String> restore(String embedded, String oldPath) async => embedded;

  String _mime(Uint8List bytes) {
    if (bytes.length >= 3 && bytes[0] == 0xff && bytes[1] == 0xd8) {
      return 'image/jpeg';
    }
    if (bytes.length >= 4 && bytes[0] == 0x89 && bytes[1] == 0x50) {
      return 'image/png';
    }
    return 'image/jpeg';
  }
}
