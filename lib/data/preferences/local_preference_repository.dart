import 'dart:convert';

import 'package:dressee/domain/recommendation/outfit_feedback.dart';

import '../local/local_storage.dart';
import '../local/local_write_queue.dart';
import 'backup_reminder_repository.dart';
import 'preference_repository.dart';

/// A [PreferenceRepository] that keeps a JSON array of verdicts in
/// [LocalStorage]. Corrupt or wrongly shaped data is treated as empty.
class LocalPreferenceRepository
    implements PreferenceRepository, BackupReminderRepository {
  LocalPreferenceRepository({required this.storage});

  static const String storageKey = 'dressee.preferences.v1';
  static const String backupReminderKey = 'dressee.backup_reminder.v1';

  final LocalStorage storage;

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
    } catch (_) {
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
      final entries = await _load();
      final sorted = entries.values.toList()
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
      final entries = await _load();
      entries[feedback.combinationKey] = feedback;
      await _persist(entries);
    });
  }

  @override
  Future<void> remove(List<String> itemIds) {
    return runLocalWrite(storage, storageKey, () async {
      final entries = await _load();
      if (entries.remove(combinationKeyFor(itemIds)) == null) {
        return;
      }
      await _persist(entries);
    });
  }

  Future<Map<String, OutfitFeedback>> _load() async {
    final raw = await storage.read(storageKey);
    if (raw == null) {
      return <String, OutfitFeedback>{};
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return <String, OutfitFeedback>{};
      }
      final entries = <String, OutfitFeedback>{};
      for (final element in decoded) {
        if (element is! Map) {
          return <String, OutfitFeedback>{};
        }
        final feedback = OutfitFeedback.fromJson(
          Map<String, dynamic>.from(element),
        );
        entries[feedback.combinationKey] = feedback;
      }
      return entries;
    } catch (_) {
      return <String, OutfitFeedback>{};
    }
  }

  Future<void> _persist(Map<String, OutfitFeedback> entries) async {
    final encoded = jsonEncode(
      entries.values.map((feedback) => feedback.toJson()).toList(),
    );
    await storage.write(storageKey, encoded);
  }
}
