import 'package:dressee/domain/recommendation/outfit_feedback.dart';

import 'backup_reminder_repository.dart';
import 'preference_repository.dart';

/// In-memory [PreferenceRepository] keyed by outfit combination.
class InMemoryPreferenceRepository
    implements PreferenceRepository, BackupReminderRepository {
  InMemoryPreferenceRepository({
    Iterable<OutfitFeedback> initialFeedback = const <OutfitFeedback>[],
  }) {
    for (final feedback in initialFeedback) {
      _feedback[feedback.combinationKey] = feedback;
    }
  }

  final Map<String, OutfitFeedback> _feedback = <String, OutfitFeedback>{};
  DateTime? _lastBackupAt;
  DateTime? _snoozedUntil;

  @override
  Future<BackupReminderSettings> getBackupReminderSettings() async =>
      BackupReminderSettings(
        lastBackupAt: _lastBackupAt,
        snoozedUntil: _snoozedUntil,
      );

  @override
  Future<void> recordBackupCreated(DateTime createdAt) async {
    _lastBackupAt = createdAt;
    _snoozedUntil = null;
  }

  @override
  Future<void> snoozeBackupReminder(DateTime until) async {
    _snoozedUntil = until;
  }

  @override
  Future<List<OutfitFeedback>> getAll() async {
    final sorted = _feedback.values.toList()
      ..sort((a, b) {
        final byDate = a.updatedAt.compareTo(b.updatedAt);
        return byDate != 0
            ? byDate
            : a.combinationKey.compareTo(b.combinationKey);
      });
    return List<OutfitFeedback>.unmodifiable(sorted);
  }

  @override
  Future<void> save(OutfitFeedback feedback) async {
    _feedback[feedback.combinationKey] = feedback;
  }

  @override
  Future<void> remove(List<String> itemIds) async {
    _feedback.remove(combinationKeyFor(itemIds));
  }
}
