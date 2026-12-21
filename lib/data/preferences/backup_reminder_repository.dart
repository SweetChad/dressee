/// Settings related to reminding the user about backups.
class BackupReminderSettings {
  const BackupReminderSettings({this.lastBackupAt, this.snoozedUntil});

  final DateTime? lastBackupAt;
  final DateTime? snoozedUntil;
}

/// Read/write access to local backup reminder settings.
abstract interface class BackupReminderRepository {
  /// Returns the stored reminder settings, or defaults when none exist.
  Future<BackupReminderSettings> getBackupReminderSettings();

  /// Records that a backup was saved at [createdAt] and clears any snooze.
  Future<void> recordBackupCreated(DateTime createdAt);

  /// Hides the reminder until [until].
  Future<void> snoozeBackupReminder(DateTime until);
}
