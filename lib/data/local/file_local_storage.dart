import 'dart:convert';
import 'dart:io';

import 'package:dressee/l10n/l10n.dart';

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
class FileLocalStorage
    implements
        RecoverableLocalStorage,
        TransactionalLocalStorage,
        MigrationBackupLocalStorage {
  FileLocalStorage(String directoryPath)
    : _directory = Directory(directoryPath) {
    _directory.createSync(recursive: true);
    _removeStaleTemporaryFiles();
    _recoverInterruptedImport();
  }

  FileLocalStorage._(this._directory);

  /// Creates a storage without blocking the caller on directory setup,
  /// temporary-file cleanup and interrupted-import recovery.
  static Future<FileLocalStorage> open(String directoryPath) async {
    final storage = FileLocalStorage._(Directory(directoryPath));
    await storage._directory.create(recursive: true);
    await storage._removeStaleTemporaryFilesAsync();
    await storage._recoverInterruptedImportAsync();
    return storage;
  }

  /// Name of the durable journal kept during a backup import.
  static const String importSnapshotFileName = '.import_snapshot.json';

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

  File get _importSnapshotFile => File(
    '${_directory.path}${Platform.pathSeparator}$importSnapshotFileName',
  );

  @override
  Future<void> beginImportSnapshot(Iterable<String> keys) async {
    final values = <String, String?>{};
    for (final key in keys) {
      values[key] = await read(key);
    }
    await _writeImportSnapshot(<String, dynamic>{
      'status': 'in_progress',
      'values': values,
    });
  }

  @override
  Future<void> markImportComplete() async {
    final journal = await _readImportSnapshot();
    await _writeImportSnapshot(<String, dynamic>{
      ...journal,
      'status': 'complete',
    });
  }

  @override
  Future<void> restoreImportSnapshot() async {
    final journal = await _readImportSnapshot();
    final values = _decodeImportSnapshotValues(journal);
    for (final entry in values.entries) {
      final value = entry.value;
      if (value == null) {
        await delete(entry.key);
      } else {
        await write(entry.key, value);
      }
    }
    await _writeImportSnapshot(<String, dynamic>{
      ...journal,
      'status': 'rolled_back',
    });
  }

  Future<Map<String, dynamic>> _readImportSnapshot() async {
    final content = await _readIfPresent(_importSnapshotFile);
    if (content == null) {
      throw StateError(appStrings.fileImportSnapshotMissing);
    }
    final decoded = jsonDecode(content);
    if (decoded is! Map) {
      throw FormatException(appStrings.fileImportSnapshotCorrupt);
    }
    final journal = Map<String, dynamic>.from(decoded);
    if (journal['status'] is! String || journal['values'] is! Map) {
      throw FormatException(appStrings.fileImportSnapshotCorrupt);
    }
    return journal;
  }

  Map<String, String?> _decodeImportSnapshotValues(
    Map<String, dynamic> journal,
  ) {
    final raw = journal['values'] as Map;
    final values = <String, String?>{};
    for (final entry in raw.entries) {
      if (entry.key is! String ||
          (entry.value != null && entry.value is! String)) {
        throw FormatException(appStrings.fileImportSnapshotCorrupt);
      }
      values[entry.key as String] = entry.value as String?;
    }
    return values;
  }

  Future<void> _writeImportSnapshot(Map<String, dynamic> journal) async {
    final file = _importSnapshotFile;
    final temporary = File('${file.path}.tmp');
    try {
      await temporary.writeAsString(jsonEncode(journal), flush: true);
      await temporary.rename(file.path);
    } on Object catch (_) {
      await _deleteIfExists(temporary);
      rethrow;
    }
  }

  void _recoverInterruptedImport() {
    final file = _importSnapshotFile;
    if (!file.existsSync()) {
      return;
    }

    late final Map<String, dynamic> journal;
    late final Map<String, String?> values;
    try {
      final raw = file.readAsStringSync();
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        throw const FormatException('bad snapshot');
      }
      journal = Map<String, dynamic>.from(decoded);
      if (journal['status'] is! String) {
        throw const FormatException('bad snapshot');
      }
      if (journal['status'] == 'complete' ||
          journal['status'] == 'rolled_back') {
        file.deleteSync();
        return;
      }
      if (journal['status'] != 'in_progress') {
        throw const FormatException('bad snapshot');
      }
      values = _decodeImportSnapshotValues(journal);
    } on Object catch (_) {
      final timestamp = DateTime.now().microsecondsSinceEpoch;
      try {
        file.renameSync('${file.path}.corrupt-$timestamp');
      } on Object catch (_) {
        // Leave the journal in place rather than blocking startup.
      }
      return;
    }

    try {
      for (final entry in values.entries) {
        final target = _fileFor(entry.key);
        final value = entry.value;
        if (value == null) {
          _deleteFileSync(target);
          _deleteFileSync(File('${target.path}.bak'));
          _deleteFileSync(File('${target.path}.tmp'));
        } else {
          final temporary = File('${target.path}.tmp');
          temporary.writeAsStringSync(value, flush: true);
          temporary.renameSync(target.path);
        }
      }
      file.deleteSync();
    } on Object catch (_) {
      // Recovery is best-effort; keep the journal for the next startup.
    }
  }

  Future<void> _removeStaleTemporaryFilesAsync() async {
    try {
      if (!await _directory.exists()) {
        return;
      }
      await for (final entity in _directory.list()) {
        if (entity is File && entity.path.endsWith('.tmp')) {
          try {
            await entity.delete();
          } on Object catch (_) {
            // Ignore files we cannot remove; they are ignored on reads.
          }
        }
      }
    } on Object catch (_) {
      // A startup cleanup failure must not prevent storage creation.
    }
  }

  Future<void> _recoverInterruptedImportAsync() async {
    final file = _importSnapshotFile;
    if (!await file.exists()) {
      return;
    }

    late final Map<String, dynamic> journal;
    late final Map<String, String?> values;
    try {
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        throw const FormatException('bad snapshot');
      }
      journal = Map<String, dynamic>.from(decoded);
      if (journal['status'] is! String) {
        throw const FormatException('bad snapshot');
      }
      if (journal['status'] == 'complete' ||
          journal['status'] == 'rolled_back') {
        try {
          await file.delete();
        } on Object catch (_) {
          // Keeping the journal is harmless; it is cleaned next startup.
        }
        return;
      }
      if (journal['status'] != 'in_progress') {
        throw const FormatException('bad snapshot');
      }
      values = _decodeImportSnapshotValues(journal);
    } on Object catch (_) {
      final timestamp = DateTime.now().microsecondsSinceEpoch;
      try {
        await file.rename('${file.path}.corrupt-$timestamp');
      } on Object catch (_) {
        // Leave the journal in place rather than blocking startup.
      }
      return;
    }

    try {
      for (final entry in values.entries) {
        final target = _fileFor(entry.key);
        final value = entry.value;
        if (value == null) {
          await _deleteIfExists(target);
          await _deleteIfExists(File('${target.path}.bak'));
          await _deleteIfExists(File('${target.path}.tmp'));
        } else {
          final temporary = File('${target.path}.tmp');
          try {
            await temporary.writeAsString(value, flush: true);
            await temporary.rename(target.path);
          } on Object catch (_) {
            await _deleteIfExists(temporary);
            rethrow;
          }
        }
      }
      try {
        await file.delete();
      } on Object catch (_) {
        // Keeping the journal is harmless; it is cleaned next startup.
      }
    } on Object catch (_) {
      // Recovery is best-effort; keep the journal for the next startup.
    }
  }

  void _deleteFileSync(File file) {
    try {
      if (file.existsSync()) {
        file.deleteSync();
      }
    } on Object catch (_) {
      // Best-effort cleanup.
    }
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
    } on Object catch (_) {
      await _deleteIfExists(temporary);
      rethrow;
    }
  }

  @override
  Future<void> writePremigrateBackup(String key, String value) async {
    final target = File('${_fileFor(key).path}.premigrate');
    final temporary = File('${target.path}.tmp');
    try {
      await temporary.writeAsString(value, flush: true);
      await temporary.rename(target.path);
    } on Object catch (_) {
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
    } on Object catch (_) {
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
    } on Object catch (_) {
      // Keeping the damaged file is best-effort; recovery still proceeds.
    }
  }

  Future<void> _deleteIfExists(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } on Object catch (_) {
      // Best-effort cleanup.
    }
  }

  void _removeStaleTemporaryFiles() {
    try {
      for (final entity in _directory.listSync()) {
        if (entity is File && entity.path.endsWith('.tmp')) {
          try {
            entity.deleteSync();
          } on Object catch (_) {
            // Ignore files we cannot remove; they are ignored on reads.
          }
        }
      }
    } on Object catch (_) {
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
    } on Object catch (_) {
      return false;
    }
  }

  /// Replaces characters that are unsafe in file names with underscores.
  static String sanitizeKey(String key) {
    final sanitized = key.replaceAll(_unsafeCharacters, '_');
    return sanitized.isEmpty ? '_' : sanitized;
  }
}
