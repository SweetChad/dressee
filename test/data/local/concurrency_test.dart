import 'package:dressee/data/local/local.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

/// Storage whose reads are slow enough for two mutations to overlap.
class SlowReadStorage implements LocalStorage {
  final Map<String, String> values = <String, String>{};

  @override
  Future<String?> read(String key) async {
    final value = values[key];
    await Future<void>.delayed(const Duration(milliseconds: 20));
    return value;
  }

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }
}

WardrobeItem buildItem(String id) => WardrobeItem(
  id: id,
  name: 'Item $id',
  category: ItemCategory.top,
  colors: const <String>['#FFFFFF'],
  seasons: Season.values.toSet(),
  formality: Formality.casual,
  pattern: Pattern.solid,
  createdAt: DateTime.utc(2026, 12, 14),
);

Outfit buildOutfit(String id) => Outfit(
  id: id,
  name: 'Outfit $id',
  itemIds: const <String>['item-1'],
  context: const OutfitContext(),
  createdAt: DateTime.utc(2026, 12, 14),
);

void main() {
  test('concurrent library writes keep both changes', () async {
    final storage = SlowReadStorage();
    final repository = LocalLibraryRepository(storage: storage);

    await Future.wait(<Future<void>>[
      repository.addFavorite(buildOutfit('fav')),
      repository.addToHistory(
        buildOutfit('hist'),
        DateTime.utc(2026, 12, 20),
      ),
    ]);

    expect(await repository.getFavorites(), hasLength(1));
    expect(await repository.getHistory(), hasLength(1));
  });

  test('concurrent wardrobe saves keep both items', () async {
    final storage = SlowReadStorage();
    final repository = LocalWardrobeRepository(storage: storage);

    await Future.wait(<Future<void>>[
      repository.save(buildItem('one')),
      repository.save(buildItem('two')),
    ]);

    final items = await repository.getAll();
    expect(items.map((item) => item.id), unorderedEquals(<String>['one', 'two']));
  });

  test('concurrent outfit saves keep both outfits', () async {
    final storage = SlowReadStorage();
    final repository = LocalOutfitRepository(storage: storage);

    await Future.wait(<Future<void>>[
      repository.save(buildOutfit('one')),
      repository.save(buildOutfit('two')),
    ]);

    final outfits = await repository.getAll();
    expect(
      outfits.map((outfit) => outfit.id),
      unorderedEquals(<String>['one', 'two']),
    );
  });
}
