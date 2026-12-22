/// Persists a picked photo so that it survives app restarts.
abstract interface class PhotoStorage {
  /// Returns a durable path or URL for the photo at [sourcePath].
  Future<String> persist(String sourcePath);
}

/// Optional capability for photo storages that can remove a persisted photo.
///
/// Kept separate from [PhotoStorage] so existing implementations and test
/// fakes stay source-compatible.
abstract interface class PhotoStorageDeleter {
  /// Removes the durable photo at [path] when it is owned by this storage.
  Future<void> delete(String path);
}

/// Keeps the original path untouched.
///
/// Used as the default in widget tests and as a safe fallback when platform
/// storage is unavailable.
class PassthroughPhotoStorage implements PhotoStorage {
  const PassthroughPhotoStorage();

  @override
  Future<String> persist(String sourcePath) async => sourcePath;
}
