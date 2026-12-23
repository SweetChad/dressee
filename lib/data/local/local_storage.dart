/// Minimal key/value persistence used by the local repositories.
///
/// Implementations may be backed by memory, files or a browser store; the
/// repositories only depend on this interface so they stay platform agnostic.
abstract interface class LocalStorage {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);
}

/// Raised when browser storage rejects a write because the quota is full.
class StorageQuotaException implements Exception {
  const StorageQuotaException();

  @override
  String toString() => 'StorageQuotaException';
}

/// Raised when browser storage rejects access (for example private mode).
class StorageUnavailableException implements Exception {
  const StorageUnavailableException([this.message]);

  final String? message;

  @override
  String toString() =>
      'StorageUnavailableException${message == null ? '' : ': $message'}';
}

/// Raised when stored data is non-empty and cannot be read at all.
///
/// Repositories enter read-only mode in this state so the damaged value is
/// never overwritten by the next save or delete.
class LocalStorageReadOnlyException implements Exception {
  const LocalStorageReadOnlyException(this.key);

  final String key;

  @override
  String toString() =>
      'Данные в хранилище ($key) не читаются. Репозиторий переведён в режим '
      '«только чтение»: сохранение и удаление отключены, файл не изменяется.';
}

/// Returns a user-facing local storage error message for [error].
String storageErrorMessage(Object error, String fallback) {
  if (error is StorageQuotaException) {
    return 'Недостаточно места в браузере. Удалите лишние фото и сделайте '
        'резервную копию.';
  }
  if (error is StorageUnavailableException) {
    return 'Хранилище браузера недоступно. Проверьте настройки приватности.';
  }
  return fallback;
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
