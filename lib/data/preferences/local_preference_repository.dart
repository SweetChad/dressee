import 'dart:convert';

import 'package:dressee/domain/recommendation/outfit_feedback.dart';

import '../local/local_data_changes.dart';
import '../local/local_data_migrations.dart';
import '../local/local_record_quarantine.dart';
import '../local/local_storage.dart';
import '../local/local_storage_keys.dart';
import '../local/local_write_queue.dart';
import 'backup_reminder_repository.dart';
import 'preference_repository.dart';

/// A [PreferenceRepository] that keeps a JSON array of verdicts in
/// [LocalStorage].
///
/// Feedback records are parsed one by one: unparseable records are moved to a
/// separate quarantine key while valid ones stay available. If the stored
/// value cannot be read at all, the repository switches to read-only mode and
/// refuses to overwrite it.
class LocalPreferenceRepository
    implements PreferenceRepository, BackupReminderRepository {
  LocalPreferenceRepository({
    required this.storage,
    this.schemaNotices,
    this.changes,
  });

  static const String storageKey = LocalStorageKeys.preferences;
  static const String quarantineKey = '$storageKey.quarantine';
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
      _ensureWritable(data);
      data.entries[feedback.combinationKey] = feedback;
      await _persist(data);
    });
  }

  @override
  Future<void> remove(List<String> itemIds) {
    return runLocalWrite(storage, storageKey, () async {
      final data = await _load();
      _ensureWritable(data);
      final key = combinationKeyFor(itemIds);
      if (data.entries.remove(key) == null) {
        return;
      }
      data.rawRecords.remove(key);
      await _persist(data);
    });
  }

  void _ensureWritable(_PreferenceData data) {
    if (data.readOnly) {
      throw const LocalStorageReadOnlyException(storageKey);
    }
  }

  Future<_PreferenceData> _load() async {
    try {
      final storedRaw = await storage.read(storageKey);
      final hasStoredContent = storedRaw != null && storedRaw.trim().isNotEmpty;
      final decoded = await LocalDataMigrations.loadCurrent(
        storage: storage,
        key: storageKey,
        listDataset: true,
        migrations: LocalDataMigrations.listMigrations,
        notifier: schemaNotices,
      );
      if (decoded == null) {
        return hasStoredContent
            ? _PreferenceData(readOnly: true)
            : _PreferenceData();
      }
      final rawEntries = decoded[LocalDataMigrations.itemsField];
      if (rawEntries is! List) {
        return _PreferenceData(readOnly: true);
      }
      final data = _PreferenceData();
      for (final element in rawEntries) {
        if (element is! Map) {
          data.broken.add(
            QuarantinedLocalRecord(dataset: 'items', raw: element),
          );
          continue;
        }
        final raw = Map<String, dynamic>.from(element);
        try {
          final feedback = OutfitFeedback.fromJson(raw);
          data.entries[feedback.combinationKey] = feedback;
          data.rawRecords[feedback.combinationKey] = raw;
        } on Object catch (_) {
          data.broken.add(QuarantinedLocalRecord(dataset: 'items', raw: raw));
        }
      }
      if (data.broken.isNotEmpty) {
        try {
          await LocalRecordQuarantine.record(storage, storageKey, data.broken);
        } on Object catch (_) {
          // Broken records remain in the main value and are retried on save.
        }
      }
      return data;
    } on UnsupportedSchemaVersionException {
      rethrow;
    } on Object catch (_) {
      return _PreferenceData(readOnly: true);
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
    if (data.broken.isNotEmpty) {
      await LocalRecordQuarantine.record(storage, storageKey, data.broken);
    }
    await storage.write(storageKey, encoded);
    changes?.notifyChanged();
  }
}

class _PreferenceData {
  _PreferenceData({this.readOnly = false});

  final bool readOnly;
  final Map<String, OutfitFeedback> entries = <String, OutfitFeedback>{};
  final Map<String, Map<String, dynamic>> rawRecords =
      <String, Map<String, dynamic>>{};
  final List<QuarantinedLocalRecord> broken = <QuarantinedLocalRecord>[];
}
