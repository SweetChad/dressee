import 'dart:io';
import 'dart:typed_data';

import 'recognition_image_loader_common.dart';

/// Loads image bytes from a local file or a `data:` URL.
Future<Uint8List> loadRecognitionImageBytes(String path) async {
  if (path.startsWith('data:')) {
    return decodeRecognitionDataUrl(path);
  }
  return File(path).readAsBytes();
}
