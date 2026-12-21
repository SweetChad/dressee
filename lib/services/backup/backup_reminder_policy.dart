import 'package:dressee/domain/models/models.dart';

import '../../data/preferences/backup_reminder_repository.dart';

/// Decides when the non-blocking backup reminder should be shown.
abstract final class BackupReminderPolicy {
  static const Duration maxAgeSinceBackup = Duration(days: 14);
  static const Duration snoozeDuration = Duration(days: 7);
  static const int addedItemsThreshold = 5;

  /// Whether a reminder is due for the current wardrobe and settings.
  ///
  /// The reminder is shown when the data has gone more than 14 days without a
  /// backup, or when a noticeable number of items were added since the last
  /// backup. An active snooze suppresses it, and an empty wardrobe never
  /// triggers a reminder.
  static bool shouldShow({
    required BackupReminderSettings settings,
    required Iterable<WardrobeItem> items,
    required DateTime now,
  }) {
    final snoozedUntil = settings.snoozedUntil;
    if (snoozedUntil != null && snoozedUntil.isAfter(now)) {
      return false;
    }

    final wardrobe = items.toList(growable: false);
    if (wardrobe.isEmpty) {
      return false;
    }

    final lastBackupAt = settings.lastBackupAt;
    var oldest = wardrobe.first.createdAt;
    for (final item in wardrobe.skip(1)) {
      if (item.createdAt.isBefore(oldest)) {
        oldest = item.createdAt;
      }
    }
    final reference = lastBackupAt ?? oldest;
    if (now.difference(reference) > maxAgeSinceBackup) {
      return true;
    }

    final addedCount = lastBackupAt == null
        ? wardrobe.length
        : wardrobe.where((item) => item.createdAt.isAfter(lastBackupAt)).length;
    return addedCount >= addedItemsThreshold;
  }
}
