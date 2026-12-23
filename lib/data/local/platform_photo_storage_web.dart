// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:convert';
import 'dart:html' as html;
import 'dart:typed_data';

import 'photo_storage.dart';

/// Creates browser photo storage that inlines picked images as data URLs.
Future<PhotoStorage> createPlatformPhotoStorage() async {
  try {
    return WebPhotoStorage();
  } on Object catch (_) {
    return const PassthroughPhotoStorage();
  }
}

/// Reads a picked browser photo and returns a persistent `data:` URL.
///
/// Blob URLs returned by the file picker only live for the current page
/// session, so the bytes are embedded into the value stored in the wardrobe.
class WebPhotoStorage implements PhotoStorage {
  @override
  Future<String> persist(String sourcePath) async {
    if (sourcePath.startsWith('data:')) {
      return sourcePath;
    }
    try {
      final request = await html.HttpRequest.request(
        sourcePath,
        responseType: 'arraybuffer',
      );
      final response = request.response;
      final Uint8List bytes;
      if (response is ByteBuffer) {
        bytes = Uint8List.view(response);
      } else if (response is Uint8List) {
        bytes = response;
      } else if (response is List<int>) {
        bytes = Uint8List.fromList(response);
      } else {
        return sourcePath;
      }
      final mime = _detectMime(bytes);
      return 'data:$mime;base64,${base64Encode(bytes)}';
    } on Object catch (_) {
      return sourcePath;
    }
  }

  String _detectMime(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }
    if (bytes.length >= 6 &&
        bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46) {
      return 'image/gif';
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'image/webp';
    }
    return 'image/jpeg';
  }
}
