import 'package:dressee/domain/recommendation/outfit_feedback.dart';

/// Read/write access to the user's local outfit feedback.
abstract interface class PreferenceRepository {
  /// Returns all stored verdicts sorted by update time, then combination key.
  Future<List<OutfitFeedback>> getAll();

  /// Stores [feedback], replacing any earlier verdict for the same combination.
  Future<void> save(OutfitFeedback feedback);

  /// Removes the verdict for [itemIds], if any.
  Future<void> remove(List<String> itemIds);
}
