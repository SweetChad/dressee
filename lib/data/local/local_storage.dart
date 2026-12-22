/// Minimal key/value persistence used by the local repositories.
///
/// Implementations may be backed by memory, files or a browser store; the
/// repositories only depend on this interface so they stay platform agnostic.
abstract interface class LocalStorage {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);
}

/// Optional capability for storages that can keep a copy of the original
/// value next to it while migrating data to a newer schema.
abstract interface class MigrationBackupLocalStorage implements LocalStorage {
  /// Writes [value] as the pre-migration copy for [key].
  Future<void> writePremigrateBackup(String key, String value);
}

/// Optional capability for storages that keep a backup copy of JSON values.
abstract interface class RecoverableLocalStorage implements LocalStorage {
  /// Registers a callback fired once when a damaged value is restored from
  /// its backup copy.
  void setRecoveryListener(void Function()? listener);

  /// Returns and clears whether a recovery happened since the last call.
  bool takeRecoveredFromBackup();
}

/// Optional capability for storages that can snapshot several keys while they
/// are replaced, such as during a backup import.
///
/// The snapshot is durable until the next successful storage start: after
/// [markImportComplete] it is only cleaned up on the next startup, and if the
/// import is interrupted the next startup restores the captured values.
abstract interface class TransactionalLocalStorage implements LocalStorage {
  /// Captures the current values for [keys] in an in-progress snapshot.
  Future<void> beginImportSnapshot(Iterable<String> keys);

  /// Marks the snapshot as successfully imported. The snapshot is kept until
  /// the next startup, when it is deleted.
  Future<void> markImportComplete();

  /// Restores the values captured by [beginImportSnapshot]. If restoring fails
  /// partway, the snapshot stays available for the next startup recovery.
  Future<void> restoreImportSnapshot();
}
