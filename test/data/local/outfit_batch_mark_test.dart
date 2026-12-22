import 'package:dressee/data/data.dart';
import 'package:dressee/data/local/local.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

class _CountingStorage extends InMemoryLocalStorage {
  int writes = 0;

  @override
  Future<void> write(String key, String value) {
    writes += 1;
    return super.write(key, value);
  }
}

Outfit _outfit(String id) => Outfit(
  id: id,
  name: id,
  itemIds: const <String>['item-1'],
  context: const OutfitContext(),
  createdAt: DateTime.utc(2026, 12, 1),
);

void main() {
  test('markManyShown updates all outfits in a single write', () async {
    final storage = _CountingStorage();
    final repository = LocalOutfitRepository(storage: storage);
    await repository.save(_outfit('outfit-1'));
    await repository.save(_outfit('outfit-2'));
    await repository.save(_outfit('outfit-3'));
    storage.writes = 0;
    final shownAt = DateTime.utc(2026, 12, 20, 9, 30);

    await repository.markManyShown(
      <String>['outfit-1', 'outfit-2', 'missing'],
      shownAt,
    );

    expect(storage.writes, 1);
    final saved = await repository.getAll();
    expect(
      saved.firstWhere((outfit) => outfit.id == 'outfit-1').lastShownAt,
      shownAt,
    );
    expect(
      saved.firstWhere((outfit) => outfit.id == 'outfit-2').lastShownAt,
      shownAt,
    );
    expect(
      saved.firstWhere((outfit) => outfit.id == 'outfit-3').lastShownAt,
      isNull,
    );
  });

  test('markOutfitsShown falls back to markShown on plain repositories', () async {
    final repository = InMemoryOutfitRepository(
      initialOutfits: <Outfit>[_outfit('outfit-1')],
    );
    final shownAt = DateTime.utc(2026, 12, 20, 9, 30);

    await markOutfitsShown(repository, <String>['outfit-1'], shownAt);

    expect((await repository.getById('outfit-1'))!.lastShownAt, shownAt);
  });
}
