// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:html' as html;
import 'dart:typed_data';

import 'recognition_image_loader_common.dart';

/// Loads image bytes from a browser URL (`blob:`, relative URL) or `data:` URL.
Future<Uint8List> loadRecognitionImageBytes(String path) async {
  if (path.startsWith('data:')) {
    return decodeRecognitionDataUrl(path);
  }
  final request = await html.HttpRequest.request(
    path,
    responseType: 'arraybuffer',
  );
  final response = request.response;
  if (response is ByteBuffer) {
    return Uint8List.view(response);
  }
  if (response is Uint8List) {
    return response;
  }
  if (response is List<int>) {
    return Uint8List.fromList(response);
  }
  throw const FormatException('Cannot read image bytes');
}
