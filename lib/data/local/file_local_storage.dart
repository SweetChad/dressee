import 'dart:convert';
import 'dart:io';

import 'local_storage.dart';

/// A [LocalStorage] that stores every value in its own JSON file.
///
/// Files live directly under the configured directory and are named after a
/// sanitized version of the key. Writes go to a temporary file first and are
/// then renamed, which keeps a half-written value from being observed.
///
/// For JSON values the previous valid version is rotated into a `.bak` file
/// before replacement. If the main file is damaged later, reads fall back to
/// that backup and the damaged file is quarantined as `.corrupt-<time>`.
///
/// This implementation uses `dart:io`, so it is intentionally not exported from
/// the local barrel nor referenced by the shared repositories; that keeps web
/// builds free of `dart:io`.
class FileLocalStorage implements RecoverableLocalStorage {
  FileLocalStorage(String directoryPath)
    : _directory = Directory(directoryPath) {
    _directory.createSync(recursive: true);
    _removeStaleTemporaryFiles();
  }

  final Directory _directory;
  bool _recoveredFromBackup = false;
  void Function()? _recoveryListener;

  static final RegExp _unsafeCharacters = RegExp(r'[^A-Za-z0-9._-]');

  @override
  void setRecoveryListener(void Function()? listener) {
    _recoveryListener = listener;
  }

  @override
  bool takeRecoveredFromBackup() {
    final value = _recoveredFromBackup;
    _recoveredFromBackup = false;
    return value;
  }

  @override
  Future<String?> read(String key) async {
    final file = _fileFor(key);
    final content = await _readIfPresent(file);
    if (content != null) {
      if (_isValidJson(content)) {
        return content;
      }
      final backup = await _readValidBackup(file);
      if (backup != null) {
        await _quarantine(file);
        _markRecovered();
        return backup;
      }
      // Keep legacy non-JSON values readable for generic key/value callers.
      return content;
    }

    final backup = await _readValidBackup(file);
    if (backup != null) {
      _markRecovered();
      return backup;
    }
    return null;
  }

  @override
  Future<void> write(String key, String value) async {
    final file = _fileFor(key);
    final temporary = File('${file.path}.tmp');
    try {
      await temporary.writeAsString(value, flush: true);
      if (!_isValidJson(value)) {
        // Legacy non-JSON callers still get an atomic replacement.
        await temporary.rename(file.path);
        return;
      }

      final written = await temporary.readAsString();
      try {
        jsonDecode(written);
      } on FormatException {
        await _deleteIfExists(temporary);
        rethrow;
      }

      final existing = await _readIfPresent(file);
      if (existing != null && _isValidJson(existing)) {
        final backup = File('${file.path}.bak');
        final backupTemporary = File('${backup.path}.tmp');
        await backupTemporary.writeAsString(existing, flush: true);
        await backupTemporary.rename(backup.path);
      }

      await temporary.rename(file.path);
    } catch (_) {
      await _deleteIfExists(temporary);
      rethrow;
    }
  }

  @override
  Future<void> delete(String key) async {
    final file = _fileFor(key);
    await _deleteIfExists(file);
    await _deleteIfExists(File('${file.path}.bak'));
    await _deleteIfExists(File('${file.path}.tmp'));
  }

  File _fileFor(String key) {
    final name = sanitizeKey(key);
    return File('${_directory.path}${Platform.pathSeparator}$name.json');
  }

  Future<String?> _readIfPresent(File file) async {
    try {
      if (!await file.exists()) {
        return null;
      }
      return await file.readAsString();
    } catch (_) {
      return null;
    }
  }

  Future<String?> _readValidBackup(File file) async {
    final backup = File('${file.path}.bak');
    final content = await _readIfPresent(backup);
    if (content == null || !_isValidJson(content)) {
      return null;
    }
    return content;
  }

  Future<void> _quarantine(File file) async {
    try {
      if (!await file.exists()) {
        return;
      }
      final suffix = DateTime.now().microsecondsSinceEpoch;
      final target = File('${file.path}.corrupt-$suffix');
      await file.rename(target.path);
    } catch (_) {
      // Keeping the damaged file is best-effort; recovery still proceeds.
    }
  }

  Future<void> _deleteIfExists(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Best-effort cleanup.
    }
  }

  void _removeStaleTemporaryFiles() {
    try {
      for (final entity in _directory.listSync()) {
        if (entity is File && entity.path.endsWith('.tmp')) {
          try {
            entity.deleteSync();
          } catch (_) {
            // Ignore files we cannot remove; they are ignored on reads.
          }
        }
      }
    } catch (_) {
      // A startup cleanup failure must not prevent storage creation.
    }
  }

  void _markRecovered() {
    _recoveredFromBackup = true;
    _recoveryListener?.call();
  }

  static bool _isValidJson(String raw) {
    try {
      jsonDecode(raw);
      return true;
    } on FormatException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Replaces characters that are unsafe in file names with underscores.
  static String sanitizeKey(String key) {
    final sanitized = key.replaceAll(_unsafeCharacters, '_');
    return sanitized.isEmpty ? '_' : sanitized;
  }
}
