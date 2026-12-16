/// Persists a picked photo so that it survives app restarts.
abstract interface class PhotoStorage {
  /// Returns a durable path or URL for the photo at [sourcePath].
  Future<String> persist(String sourcePath);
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
