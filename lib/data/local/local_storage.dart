/// Minimal key/value persistence used by the local repositories.
///
/// Implementations may be backed by memory, files or a browser store; the
/// repositories only depend on this interface so they stay platform agnostic.
abstract interface class LocalStorage {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);
}
