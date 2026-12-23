import 'dart:convert';

import 'package:dressee/domain/recommendation/outfit_feedback.dart';

import '../local/local_data_changes.dart';
import '../local/local_data_migrations.dart';
import '../local/local_storage.dart';
import '../local/local_storage_keys.dart';
import '../local/local_write_queue.dart';
import 'backup_reminder_repository.dart';
import 'preference_repository.dart';

/// A [PreferenceRepository] that keeps a JSON array of verdicts in
/// [LocalStorage]. Corrupt or wrongly shaped data is treated as empty.
class LocalPreferenceRepository
    implements PreferenceRepository, BackupReminderRepository {
  LocalPreferenceRepository({
    required this.storage,
    this.schemaNotices,
    this.changes,
  });

  static const String storageKey = LocalStorageKeys.preferences;
  static const String backupReminderKey = 'dressee.backup_reminder.v1';

  final LocalStorage storage;
  final SchemaVersionNotifier? schemaNotices;
  final LocalDataChanges? changes;

  @override
  Future<BackupReminderSettings> getBackupReminderSettings() {
    return runLocalWrite(storage, backupReminderKey, _loadBackupReminder);
  }

  @override
  Future<void> recordBackupCreated(DateTime createdAt) {
    return runLocalWrite(storage, backupReminderKey, () async {
      await _persistBackupReminder(
        BackupReminderSettings(lastBackupAt: createdAt),
      );
    });
  }

  @override
  Future<void> snoozeBackupReminder(DateTime until) {
    return runLocalWrite(storage, backupReminderKey, () async {
      final current = await _loadBackupReminder();
      await _persistBackupReminder(
        BackupReminderSettings(
          lastBackupAt: current.lastBackupAt,
          snoozedUntil: until,
        ),
      );
    });
  }

  Future<BackupReminderSettings> _loadBackupReminder() async {
    final raw = await storage.read(backupReminderKey);
    if (raw == null) {
      return const BackupReminderSettings();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return const BackupReminderSettings();
      }
      DateTime? parseDate(Object? value) =>
          value is String ? DateTime.tryParse(value) : null;
      return BackupReminderSettings(
        lastBackupAt: parseDate(decoded['lastBackupAt']),
        snoozedUntil: parseDate(decoded['snoozedUntil']),
      );
    } on Object catch (_) {
      return const BackupReminderSettings();
    }
  }

  Future<void> _persistBackupReminder(BackupReminderSettings settings) async {
    await storage.write(
      backupReminderKey,
      jsonEncode(<String, dynamic>{
        if (settings.lastBackupAt != null)
          'lastBackupAt': settings.lastBackupAt!.toIso8601String(),
        if (settings.snoozedUntil != null)
          'snoozedUntil': settings.snoozedUntil!.toIso8601String(),
      }),
    );
  }

  @override
  Future<List<OutfitFeedback>> getAll() {
    return runLocalWrite(storage, storageKey, () async {
      final data = await _load();
      final sorted = data.entries.values.toList()
        ..sort((a, b) {
          final byDate = a.updatedAt.compareTo(b.updatedAt);
          return byDate != 0
              ? byDate
              : a.combinationKey.compareTo(b.combinationKey);
        });
      return List<OutfitFeedback>.unmodifiable(sorted);
    });
  }

  @override
  Future<void> save(OutfitFeedback feedback) {
    return runLocalWrite(storage, storageKey, () async {
      final data = await _load();
      data.entries[feedback.combinationKey] = feedback;
      await _persist(data);
    });
  }

  @override
  Future<void> remove(List<String> itemIds) {
    return runLocalWrite(storage, storageKey, () async {
      final data = await _load();
      final key = combinationKeyFor(itemIds);
      if (data.entries.remove(key) == null) {
        return;
      }
      data.rawRecords.remove(key);
      await _persist(data);
    });
  }

  Future<_PreferenceData> _load() async {
    try {
      final decoded = await LocalDataMigrations.loadCurrent(
        storage: storage,
        key: storageKey,
        listDataset: true,
        migrations: LocalDataMigrations.listMigrations,
        notifier: schemaNotices,
      );
      if (decoded == null) {
        return _PreferenceData();
      }
      final rawEntries = decoded[LocalDataMigrations.itemsField];
      if (rawEntries is! List) {
        return _PreferenceData();
      }
      final data = _PreferenceData();
      for (final element in rawEntries) {
        if (element is! Map) {
          return _PreferenceData();
        }
        final raw = Map<String, dynamic>.from(element);
        final feedback = OutfitFeedback.fromJson(raw);
        data.entries[feedback.combinationKey] = feedback;
        data.rawRecords[feedback.combinationKey] = raw;
      }
      return data;
    } on UnsupportedSchemaVersionException {
      rethrow;
    } on Object catch (_) {
      return _PreferenceData();
    }
  }

  Future<void> _persist(_PreferenceData data) async {
    final records = data.entries.values
        .map((feedback) {
          final raw = data.rawRecords[feedback.combinationKey];
          final json = feedback.toJson();
          return raw == null ? json : <String, dynamic>{...raw, ...json};
        })
        .toList(growable: false);
    final encoded = jsonEncode(<String, dynamic>{
      LocalDataMigrations.versionField: LocalDataMigrations.currentVersion,
      LocalDataMigrations.itemsField: records,
    });
    await storage.write(storageKey, encoded);
    changes?.notifyChanged();
  }
}

class _PreferenceData {
  final Map<String, OutfitFeedback> entries = <String, OutfitFeedback>{};
  final Map<String, Map<String, dynamic>> rawRecords =
      <String, Map<String, dynamic>>{};
}
