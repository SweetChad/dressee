/// Minimal key/value persistence used by the local repositories.
///
/// Implementations may be backed by memory, files or a browser store; the
/// repositories only depend on this interface so they stay platform agnostic.
abstract interface class LocalStorage {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);
}

/// Optional capability for storages that keep a backup copy of JSON values.
abstract interface class RecoverableLocalStorage implements LocalStorage {
  /// Registers a callback fired once when a damaged value is restored from
  /// its backup copy.
  void setRecoveryListener(void Function()? listener);

  /// Returns and clears whether a recovery happened since the last call.
  bool takeRecoveredFromBackup();
}
