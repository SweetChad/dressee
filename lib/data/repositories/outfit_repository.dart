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

/// Optional batching capability for repositories that can update several
/// outfits in a single storage write.
abstract interface class BatchOutfitRepository {
  Future<void> markManyShown(Iterable<String> ids, DateTime shownAt);

  Future<void> saveMany(Iterable<Outfit> outfits);
}

/// Marks several outfits as shown, using one batch write when supported.
Future<void> markOutfitsShown(
  OutfitRepository repository,
  Iterable<String> ids,
  DateTime shownAt,
) async {
  final uniqueIds = ids.toSet();
  if (uniqueIds.isEmpty) {
    return;
  }
  if (repository is BatchOutfitRepository) {
    await (repository as BatchOutfitRepository).markManyShown(
      uniqueIds,
      shownAt,
    );
    return;
  }
  for (final id in uniqueIds) {
    await repository.markShown(id, shownAt);
  }
}
