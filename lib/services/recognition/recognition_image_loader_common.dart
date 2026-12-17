import 'dart:convert';
import 'dart:typed_data';

/// Decodes an image embedded as a `data:` URL.
Uint8List decodeRecognitionDataUrl(String path) {
  final comma = path.indexOf(',');
  if (!path.startsWith('data:') || comma < 0) {
    throw const FormatException('Invalid image data URL');
  }
  final metadata = path.substring(5, comma).toLowerCase();
  final payload = path.substring(comma + 1);
  if (metadata.contains(';base64')) {
    return base64Decode(payload);
  }
  return Uint8List.fromList(utf8.encode(Uri.decodeComponent(payload)));
}
