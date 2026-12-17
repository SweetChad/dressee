import 'dart:typed_data';

/// Image loading is unavailable on unsupported platforms.
Future<Uint8List> loadRecognitionImageBytes(String path) {
  throw UnsupportedError(
    'Loading recognition images is not supported on this platform',
  );
}
