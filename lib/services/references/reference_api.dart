/// A search backend for licensed stock reference photos.
///
/// Implementations may call a real stock API; callers must tolerate failures
/// and hide the references block when nothing usable comes back.
abstract interface class ReferenceApi {
  /// Searches for photos matching [query].
  ///
  /// Entries are returned as raw JSON-like maps so that different providers
  /// (Unsplash, Pexels, ...) can share one mapping layer.
  Future<List<Map<String, dynamic>>> search(String query);
}
