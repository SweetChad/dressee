import 'dart:convert';

import 'package:dressee/l10n/l10n.dart';

import 'local_storage.dart';

/// Announces local datasets that were left untouched because they were saved
/// by a newer app version.
class SchemaVersionNotifier {
  final Set<String> _blockedKeys = <String>{};
  final List<void Function(String key)> _listeners =
      <void Function(String key)>[];

  /// Storage keys currently holding data with an unsupported future version.
  Set<String> get blockedKeys => Set<String>.unmodifiable(_blockedKeys);

  bool get hasBlockedKeys => _blockedKeys.isNotEmpty;

  void addListener(void Function(String key) listener) {
    _listeners.add(listener);
  }

  void removeListener(void Function(String key) listener) {
    _listeners.remove(listener);
  }

  /// Records [key] once and notifies listeners.
  void report(String key) {
    if (!_blockedKeys.add(key)) {
      return;
    }
    for (final listener in List<void Function(String key)>.of(_listeners)) {
      listener(key);
    }
  }
}

/// Raised when stored data has a schema version newer than this app knows.
class UnsupportedSchemaVersionException implements Exception {
  const UnsupportedSchemaVersionException({
    required this.key,
    required this.version,
    required this.supportedVersion,
  });

  final String key;
  final int version;
  final int supportedVersion;

  @override
  String toString() =>
      'UnsupportedSchemaVersionException($key: $version > $supportedVersion)';
}

/// One pure migration step from [fromVersion] to [toVersion].
class SchemaMigration {
  const SchemaMigration({
    required this.fromVersion,
    required this.toVersion,
    required this.migrate,
  });

  final int fromVersion;
  final int toVersion;
  final Object? Function(Object? oldJson) migrate;
}

/// Versioned local JSON storage with pure, sequential schema migrations.
abstract final class LocalDataMigrations {
  /// Current schema version written by local repositories.
  static const int currentVersion = 2;

  static const String versionField = 'schemaVersion';
  static const String itemsField = 'items';
  static const String premigrateSuffix = '.premigrate';

  static const List<SchemaMigration> listMigrations = <SchemaMigration>[
    SchemaMigration(fromVersion: 1, toVersion: 2, migrate: migrateListV1ToV2),
  ];

  static const List<SchemaMigration> libraryMigrations = <SchemaMigration>[
    SchemaMigration(
      fromVersion: 1,
      toVersion: 2,
      migrate: migrateLibraryV1ToV2,
    ),
  ];

  /// Wraps a legacy v1 list into a versioned envelope, keeping every field.
  static Map<String, dynamic> migrateListV1ToV2(Object? oldJson) {
    if (oldJson is! List) {
      throw FormatException(appStrings.migrationExpectedList);
    }
    return <String, dynamic>{
      versionField: 2,
      itemsField: oldJson
          .map(
            (element) =>
                element is Map ? Map<String, dynamic>.from(element) : element,
          )
          .toList(growable: false),
    };
  }

  /// Versions a legacy v1 library object, keeping unknown keys intact.
  static Map<String, dynamic> migrateLibraryV1ToV2(Object? oldJson) {
    if (oldJson is! Map) {
      throw FormatException(appStrings.migrationExpectedObject);
    }
    final data = Map<String, dynamic>.from(oldJson);
    if (data['favorites'] is! List || data['history'] is! List) {
      throw FormatException(appStrings.migrationLibraryCorrupt);
    }
    return <String, dynamic>{...data, versionField: 2};
  }

  /// Loads [key], migrating older schemas and saving them with a
  /// `.premigrate` copy first.
  ///
  /// Returns `null` for missing or unreadable data. Throws
  /// [UnsupportedSchemaVersionException] without writing when the stored
  /// version is newer than [currentVersion].
  static Future<Map<String, dynamic>?> loadCurrent({
    required LocalStorage storage,
    required String key,
    required bool listDataset,
    required List<SchemaMigration> migrations,
    SchemaVersionNotifier? notifier,
  }) async {
    final raw = await storage.read(key);
    if (raw == null) {
      return null;
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on Object catch (_) {
      return null;
    }

    final int version;
    final Object? current;
    if (decoded is Map && decoded.containsKey(versionField)) {
      final storedVersion = decoded[versionField];
      if (storedVersion is! int || storedVersion < 1) {
        return null;
      }
      if (storedVersion > currentVersion) {
        notifier?.report(key);
        throw UnsupportedSchemaVersionException(
          key: key,
          version: storedVersion,
          supportedVersion: currentVersion,
        );
      }
      version = storedVersion;
      current = decoded;
      if (version == currentVersion) {
        return Map<String, dynamic>.from(decoded);
      }
    } else if (listDataset) {
      if (decoded is! List) {
        return null;
      }
      version = 1;
      current = decoded;
    } else {
      if (decoded is! Map) {
        return null;
      }
      if (decoded['favorites'] is! List || decoded['history'] is! List) {
        return null;
      }
      version = 1;
      current = decoded;
    }

    Object? migrated = current;
    var fromVersion = version;
    while (fromVersion < currentVersion) {
      SchemaMigration? step;
      for (final migration in migrations) {
        if (migration.fromVersion == fromVersion) {
          step = migration;
          break;
        }
      }
      if (step == null || step.toVersion != fromVersion + 1) {
        return null;
      }
      try {
        migrated = step.migrate(migrated);
      } on Object catch (_) {
        return null;
      }
      fromVersion = step.toVersion;
    }

    if (migrated is! Map) {
      return null;
    }
    final result = Map<String, dynamic>.from(migrated);
    if (result[versionField] != currentVersion) {
      return null;
    }

    try {
      final backupStorage = storage;
      if (backupStorage is MigrationBackupLocalStorage) {
        await backupStorage.writePremigrateBackup(key, raw);
      } else {
        await storage.write('$key$premigrateSuffix', raw);
      }
      await storage.write(key, jsonEncode(result));
    } on Object catch (_) {
      return null;
    }
    return result;
  }
}
