import 'package:dressee/domain/models/models.dart';

/// Read/write access to the wardrobe catalogue.
abstract interface class WardrobeRepository {
  Future<List<WardrobeItem>> getAll();

  Future<WardrobeItem?> getById(String id);

  Future<void> save(WardrobeItem item);

  Future<void> delete(String id);
}

/// Optional batching capability for repositories that can persist several
/// wardrobe items in a single storage write.
abstract interface class BatchWardrobeRepository {
  Future<void> saveMany(Iterable<WardrobeItem> items);
}
