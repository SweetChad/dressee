import 'package:dressee/domain/models/models.dart';

import '../repositories/wardrobe_repository.dart';

/// In-memory [WardrobeRepository] backed by a map keyed by item id.
class InMemoryWardrobeRepository
    implements WardrobeRepository, BatchWardrobeRepository {
  InMemoryWardrobeRepository({
    Iterable<WardrobeItem> initialItems = const <WardrobeItem>[],
  }) {
    for (final item in initialItems) {
      _items[item.id] = item;
    }
  }

  final Map<String, WardrobeItem> _items = <String, WardrobeItem>{};

  @override
  Future<List<WardrobeItem>> getAll() async {
    final sorted = _items.values.toList()
      ..sort((a, b) {
        final byDate = a.createdAt.compareTo(b.createdAt);
        return byDate != 0 ? byDate : a.id.compareTo(b.id);
      });
    return List<WardrobeItem>.unmodifiable(sorted);
  }

  @override
  Future<WardrobeItem?> getById(String id) async => _items[id];

  @override
  Future<void> save(WardrobeItem item) async {
    _items[item.id] = item;
  }

  @override
  Future<void> saveMany(Iterable<WardrobeItem> items) async {
    for (final item in items) {
      _items[item.id] = item;
    }
  }

  @override
  Future<void> delete(String id) async {
    _items.remove(id);
  }
}
