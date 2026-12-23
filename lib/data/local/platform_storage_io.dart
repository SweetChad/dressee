import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'file_local_storage.dart';
import 'in_memory_local_storage.dart';
import 'local_storage.dart';

/// Creates a file-backed [LocalStorage] under the application documents
/// directory.
///
/// Any failure (for example `MissingPluginException` in widget tests or an
/// unwritable directory) falls back to an in-memory store so the app keeps
/// running without persistence instead of crashing.
Future<LocalStorage> createPlatformLocalStorage() async {
  try {
    final documents = await getApplicationDocumentsDirectory();
    final directory = Directory(
      '${documents.path}${Platform.pathSeparator}dressee',
    );
    return await FileLocalStorage.open(directory.path);
  } on Object catch (_) {
    return InMemoryLocalStorage();
  }
}
