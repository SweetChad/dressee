import 'dart:io';

import 'local_storage.dart';

/// A [LocalStorage] that stores every value in its own JSON file.
///
/// Files live directly under the configured directory and are named after a
/// sanitized version of the key. Writes go to a temporary file first and are
/// then renamed, which keeps a half-written value from being observed.
///
/// This implementation uses `dart:io`, so it is intentionally not exported from
/// the local barrel nor referenced by the shared repositories; that keeps web
/// builds free of `dart:io`.
class FileLocalStorage implements LocalStorage {
  FileLocalStorage(String directoryPath)
    : _directory = Directory(directoryPath) {
    _directory.createSync(recursive: true);
  }

  final Directory _directory;

  static final RegExp _unsafeCharacters = RegExp(r'[^A-Za-z0-9._-]');

  @override
  Future<String?> read(String key) async {
    final file = _fileFor(key);
    if (!await file.exists()) {
      return null;
    }
    return file.readAsString();
  }

  @override
  Future<void> write(String key, String value) async {
    final file = _fileFor(key);
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(value, flush: true);
    await temporary.rename(file.path);
  }

  @override
  Future<void> delete(String key) async {
    final file = _fileFor(key);
    if (await file.exists()) {
      await file.delete();
    }
  }

  File _fileFor(String key) {
    final name = sanitizeKey(key);
    return File('${_directory.path}${Platform.pathSeparator}$name.json');
  }

  /// Replaces characters that are unsafe in file names with underscores.
  static String sanitizeKey(String key) {
    final sanitized = key.replaceAll(_unsafeCharacters, '_');
    return sanitized.isEmpty ? '_' : sanitized;
  }
}
