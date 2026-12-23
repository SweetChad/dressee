import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'file_local_storage.dart';
import 'in_memory_local_storage.dart';
import 'local_storage.dart';

/// Creates a file-backed [LocalStorage] under the application documents
/// directory.
///
/// Any failure (for example `MissingPluginException` in widget tests or an
/// unwritable directory) falls back to an in-memory store that keeps [reason],
/// so the app keeps running and can warn that data is not being saved.
Future<LocalStorage> createPlatformLocalStorage({
  Future<LocalStorage> Function()? createPersistent,
}) async {
  try {
    return await (createPersistent ?? _openFileStorage)();
  } on Object catch (error) {
    return FallbackInMemoryLocalStorage('$error');
  }
}

Future<LocalStorage> _openFileStorage() async {
  final documents = await getApplicationDocumentsDirectory();
  final directory = Directory(
    '${documents.path}${Platform.pathSeparator}dressee',
  );
  return FileLocalStorage.open(directory.path);
}
