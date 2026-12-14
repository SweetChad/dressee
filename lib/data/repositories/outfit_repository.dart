import 'package:dressee/domain/models/models.dart';

/// Read/write access to saved outfits.
abstract interface class OutfitRepository {
  Future<List<Outfit>> getAll();

  Future<Outfit?> getById(String id);

  Future<void> save(Outfit outfit);

  Future<void> delete(String id);

  /// Records that [id] was shown at [shownAt] by updating its lastShownAt.
  Future<void> markShown(String id, DateTime shownAt);
}
