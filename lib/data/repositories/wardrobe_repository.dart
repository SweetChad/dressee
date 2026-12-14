import 'package:dressee/domain/models/models.dart';

/// Read/write access to the wardrobe catalogue.
abstract interface class WardrobeRepository {
  Future<List<WardrobeItem>> getAll();

  Future<WardrobeItem?> getById(String id);

  Future<void> save(WardrobeItem item);

  Future<void> delete(String id);
}
