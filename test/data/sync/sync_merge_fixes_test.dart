import 'package:dressee/data/data.dart';
import 'package:dressee/data/library/library.dart';
import 'package:dressee/data/sync/in_memory_sync_backend.dart';
import 'package:dressee/data/sync/sync_service.dart';
import 'package:dressee/data/sync/sync_settings.dart';
import 'package:dressee/data/sync/sync_snapshot.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

Outfit _outfit({required String name, required bool favorite}) => Outfit(
  id: 'outfit-1',
  name: name,
  itemIds: const <String>['item-1'],
  context: const OutfitContext(),
  createdAt: DateTime.utc(2026, 12, 1),
  favorite: favorite,
);

WardrobeItem _item(String id) => WardrobeItem(
  id: id,
  name: id,
  category: ItemCategory.top,
  colors: const <String>['#FFFFFF'],
  seasons: Season.values.toSet(),
  formality: Formality.casual,
  pattern: Pattern.solid,
  createdAt: DateTime.utc(2026, 12, 1),
);

class _CountingWardrobeRepository
    implements WardrobeRepository, BatchWardrobeRepository {
  int saveCalls = 0;
  int saveManyCalls = 0;
  final Map<String, WardrobeItem> items = <String, WardrobeItem>{};

  @override
  Future<List<WardrobeItem>> getAll() async => items.values.toList();

  @override
  Future<WardrobeItem?> getById(String id) async => items[id];

  @override
  Future<void> save(WardrobeItem item) async {
    saveCalls += 1;
    items[item.id] = item;
  }

  @override
  Future<void> saveMany(Iterable<WardrobeItem> batch) async {
    saveManyCalls += 1;
    for (final item in batch) {
      items[item.id] = item;
    }
  }

  @override
  Future<void> delete(String id) async {
    items.remove(id);
  }
}

void main() {
  test('favorite outfit wins a tie even when remote JSON sorts higher', () async {
    final outfits = InMemoryOutfitRepository(
      initialOutfits: <Outfit>[_outfit(name: 'Alpha', favorite: true)],
    );
    final backend = InMemorySyncBackend(
      snapshot: SyncSnapshot(
        outfits: <Outfit>[_outfit(name: 'Zulu', favorite: false)],
      ),
    );

    final result = await SyncService(
      wardrobe: InMemoryWardrobeRepository(),
      outfits: outfits,
      library: InMemoryLibraryRepository(),
      backend: backend,
      settings: const SyncSettings(enabled: true, accountId: 'user-1'),
    ).sync();

    expect(result.conflicts, 1);
    final merged = await outfits.getById('outfit-1');
    expect(merged!.favorite, isTrue);
    expect(merged.name, 'Alpha');
  });

  test('sync saves merged wardrobe items in one batch write', () async {
    final wardrobe = _CountingWardrobeRepository()
      ..items['item-1'] = _item('item-1');
    final backend = InMemorySyncBackend(
      snapshot: SyncSnapshot(items: <WardrobeItem>[_item('item-2')]),
    );

    final result = await SyncService(
      wardrobe: wardrobe,
      outfits: InMemoryOutfitRepository(),
      library: InMemoryLibraryRepository(),
      backend: backend,
      settings: const SyncSettings(enabled: true, accountId: 'user-1'),
    ).sync();

    expect(result.isSuccess, isTrue);
    expect(result.itemCount, 2);
    expect(wardrobe.saveCalls, 0);
    expect(wardrobe.saveManyCalls, 1);
  });
}
