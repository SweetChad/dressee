import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'file_photo_storage.dart';
import 'photo_storage.dart';

/// Creates file-backed photo storage under `documents/dressee/photos`.
///
/// Missing plugins (for example in widget tests) fall back to passthrough so
/// the app keeps running without losing its previous behaviour.
Future<PhotoStorage> createPlatformPhotoStorage() async {
  try {
    final documents = await getApplicationDocumentsDirectory();
    final directory = Directory(
      '${documents.path}${Platform.pathSeparator}dressee'
      '${Platform.pathSeparator}photos',
    );
    return FilePhotoStorage(directory);
  } on Object catch (_) {
    return const PassthroughPhotoStorage();
  }
}
